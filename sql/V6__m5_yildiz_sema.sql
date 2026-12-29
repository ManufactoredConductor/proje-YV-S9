-- V6: M5 modülü. Yıldız şema, ilk yükleme, artımlı yükleme (MERGE) ve rapor paneli
CREATE SCHEMA analitik;

CREATE TABLE analitik.boyut_tarih (
  tarih         date     NOT NULL,
  yil           smallint NOT NULL,
  ceyrek        smallint NOT NULL,
  ay            date     NOT NULL,                                -- ayın ilk günü
  haftanin_gunu smallint NOT NULL,                                -- 1 = Pazartesi
  gun_adi       text     NOT NULL,
  hafta_sonu    boolean  NOT NULL,
  CONSTRAINT pk_boyut_tarih PRIMARY KEY (tarih)
);
CREATE TABLE analitik.boyut_uye (
  uye_id        integer NOT NULL,
  kayit_ayi     date    NOT NULL,
  yas_grubu     text    NOT NULL,
  tavsiyeli     boolean NOT NULL,
  CONSTRAINT pk_boyut_uye PRIMARY KEY (uye_id)
);
-- Branş adı ders satırında yinelenir: raporlar branş için ek birleştirme yapmaz
CREATE TABLE analitik.boyut_ders (
  ders_id integer NOT NULL,
  ders    text    NOT NULL,
  seviye  text    NOT NULL,
  brans   text    NOT NULL,
  CONSTRAINT pk_boyut_ders PRIMARY KEY (ders_id)
);
CREATE TABLE analitik.boyut_sube (
  sube_id integer NOT NULL,
  sube    text    NOT NULL,
  il      text    NOT NULL,
  CONSTRAINT pk_boyut_sube PRIMARY KEY (sube_id)
);

-- Olgunun tanesi: bir üyenin bir oturuma yaptığı bir rezervasyon.
-- oturum_id boyut tablosu olmayan (dejenere) boyuttur. kontenjan oturuma aittir ve satırlar
-- arasında yinelenir: toplanmadan önce oturum başına bire indirilir.
CREATE TABLE analitik.olgu_rezervasyon (
  uye_id     integer      NOT NULL,
  oturum_id  integer      NOT NULL,
  tarih      date         NOT NULL,
  ders_id    integer      NOT NULL,
  sube_id    integer      NOT NULL,
  kontenjan  smallint     NOT NULL,
  katildi    smallint     NOT NULL,
  gelmedi    smallint     NOT NULL,
  iptal      smallint     NOT NULL,
  bekledi    smallint     NOT NULL,
  once_saat  numeric(8,2) NOT NULL,
  CONSTRAINT pk_olgu_rezervasyon PRIMARY KEY (uye_id, oturum_id),
  CONSTRAINT fk_olgu_uye   FOREIGN KEY (uye_id)  REFERENCES analitik.boyut_uye   ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT fk_olgu_tarih FOREIGN KEY (tarih)   REFERENCES analitik.boyut_tarih ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT fk_olgu_ders  FOREIGN KEY (ders_id) REFERENCES analitik.boyut_ders  ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT fk_olgu_sube  FOREIGN KEY (sube_id) REFERENCES analitik.boyut_sube  ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT ck_olgu_durum CHECK (katildi + gelmedi + iptal + bekledi <= 1)
);
CREATE INDEX ix_olgu_tarih ON analitik.olgu_rezervasyon (tarih);

-- Kaynak görünümleri: ilk ve artımlı yükleme aynı dönüşümü kullanır
CREATE VIEW analitik.v_kaynak_uye AS
SELECT u.uye_id, date_trunc('month', u.kayit_tarihi)::date AS kayit_ayi,
       CASE WHEN k.dogum_tarihi IS NULL THEN 'Bilinmiyor'
            WHEN extract(year FROM age(u.kayit_tarihi, k.dogum_tarihi)) < 25 THEN '25 altı'
            WHEN extract(year FROM age(u.kayit_tarihi, k.dogum_tarihi)) < 40 THEN '25-39'
            ELSE '40 ve üstü' END AS yas_grubu,
       u.tavsiye_eden_uye_id IS NOT NULL AS tavsiyeli
FROM uye AS u JOIN kisi AS k ON k.kisi_id = u.uye_id;

CREATE VIEW analitik.v_kaynak_ders AS
SELECT d.ders_id, d.ad AS ders, d.seviye, b.ad AS brans FROM grup_dersi AS d JOIN brans AS b USING (brans_id);

CREATE VIEW analitik.v_kaynak_rezervasyon AS
SELECT r.uye_id, r.oturum_id, yerel_gun(o.baslangic) AS tarih, o.ders_id, o.sube_id, o.kontenjan,
       (r.durum = 'katildi')::int::smallint AS katildi, (r.durum = 'gelmedi')::int::smallint AS gelmedi,
       (r.durum = 'iptal')::int::smallint AS iptal, (r.durum = 'beklemede')::int::smallint AS bekledi,
       round(extract(epoch FROM o.baslangic - r.talep_zamani) / 3600, 2)::numeric(8,2) AS once_saat
FROM rezervasyon AS r JOIN ders_oturumu AS o USING (oturum_id);

-- İlk yükleme
INSERT INTO analitik.boyut_tarih
SELECT g::date, extract(year FROM g), extract(quarter FROM g), date_trunc('month', g)::date, extract(isodow FROM g),
       (ARRAY['Pazartesi','Salı','Çarşamba','Perşembe','Cuma','Cumartesi','Pazar'])[extract(isodow FROM g)::int],
       extract(isodow FROM g) >= 6
FROM generate_series(timestamp '2025-01-01', timestamp '2028-12-31', interval '1 day') AS g;
INSERT INTO analitik.boyut_uye  SELECT * FROM analitik.v_kaynak_uye;
INSERT INTO analitik.boyut_ders SELECT * FROM analitik.v_kaynak_ders;
INSERT INTO analitik.boyut_sube SELECT sube_id, ad, il FROM sube;
INSERT INTO analitik.olgu_rezervasyon SELECT * FROM analitik.v_kaynak_rezervasyon;

-- Artımlı yükleme: yalnız yeni, değişen ve silinen satırları yazar; değişen olgu satırı sayısını döndürür.
-- Değişiklik yoksa hiçbir satıra dokunmaz, bu yüzden art arda çalıştırmak güvenlidir.
CREATE FUNCTION analitik.artimli_yukle() RETURNS bigint LANGUAGE plpgsql AS $$
DECLARE v_satir bigint;
BEGIN
  MERGE INTO analitik.boyut_uye AS h USING analitik.v_kaynak_uye AS k ON h.uye_id = k.uye_id
  WHEN MATCHED AND (h.kayit_ayi, h.yas_grubu, h.tavsiyeli) IS DISTINCT FROM (k.kayit_ayi, k.yas_grubu, k.tavsiyeli) THEN
    UPDATE SET kayit_ayi = k.kayit_ayi, yas_grubu = k.yas_grubu, tavsiyeli = k.tavsiyeli
  WHEN NOT MATCHED THEN INSERT VALUES (k.uye_id, k.kayit_ayi, k.yas_grubu, k.tavsiyeli);

  MERGE INTO analitik.boyut_ders AS h USING analitik.v_kaynak_ders AS k ON h.ders_id = k.ders_id
  WHEN MATCHED AND (h.ders, h.seviye, h.brans) IS DISTINCT FROM (k.ders, k.seviye, k.brans) THEN
    UPDATE SET ders = k.ders, seviye = k.seviye, brans = k.brans
  WHEN NOT MATCHED THEN INSERT VALUES (k.ders_id, k.ders, k.seviye, k.brans);

  MERGE INTO analitik.boyut_sube AS h USING sube AS k ON h.sube_id = k.sube_id
  WHEN MATCHED AND (h.sube, h.il) IS DISTINCT FROM (k.ad, k.il) THEN UPDATE SET sube = k.ad, il = k.il
  WHEN NOT MATCHED THEN INSERT VALUES (k.sube_id, k.ad, k.il);

  MERGE INTO analitik.olgu_rezervasyon AS h USING analitik.v_kaynak_rezervasyon AS k
     ON h.uye_id = k.uye_id AND h.oturum_id = k.oturum_id
  WHEN MATCHED AND (h.tarih, h.ders_id, h.sube_id, h.kontenjan, h.katildi, h.gelmedi, h.iptal, h.bekledi, h.once_saat)
       IS DISTINCT FROM (k.tarih, k.ders_id, k.sube_id, k.kontenjan, k.katildi, k.gelmedi, k.iptal, k.bekledi, k.once_saat) THEN
    UPDATE SET tarih = k.tarih, ders_id = k.ders_id, sube_id = k.sube_id, kontenjan = k.kontenjan, katildi = k.katildi,
               gelmedi = k.gelmedi, iptal = k.iptal, bekledi = k.bekledi, once_saat = k.once_saat
  WHEN NOT MATCHED BY TARGET THEN
    INSERT VALUES (k.uye_id, k.oturum_id, k.tarih, k.ders_id, k.sube_id, k.kontenjan,
                   k.katildi, k.gelmedi, k.iptal, k.bekledi, k.once_saat)
  WHEN NOT MATCHED BY SOURCE THEN DELETE;
  GET DIAGNOSTICS v_satir = ROW_COUNT;
  RETURN v_satir;
END $$;

-- Panel: ay, şube ve branş başına doluluk. Yalnız yoklaması alınmış oturumlar.
CREATE MATERIALIZED VIEW analitik.mv_panel_aylik AS
SELECT t.ay, x.sube_id, d.brans, count(*) AS oturum, sum(x.kontenjan) AS kontenjan,
       sum(x.katilan) AS katilan, sum(x.gelmeyen) AS gelmeyen, sum(x.iptal) AS iptal
FROM (SELECT oturum_id, tarih, ders_id, sube_id, kontenjan,
             sum(katildi) AS katilan, sum(gelmedi) AS gelmeyen, sum(iptal) AS iptal
      FROM analitik.olgu_rezervasyon GROUP BY oturum_id, tarih, ders_id, sube_id, kontenjan
      HAVING sum(katildi) + sum(gelmedi) > 0) AS x
JOIN analitik.boyut_tarih AS t USING (tarih)
JOIN analitik.boyut_ders AS d USING (ders_id)
GROUP BY t.ay, x.sube_id, d.brans;
CREATE UNIQUE INDEX uq_mv_panel_aylik ON analitik.mv_panel_aylik (ay, sube_id, brans);

-- Gecelik iş: CALL analitik.panel_yenile();
CREATE PROCEDURE analitik.panel_yenile() LANGUAGE plpgsql AS $$
BEGIN
  PERFORM analitik.artimli_yukle();
  REFRESH MATERIALIZED VIEW CONCURRENTLY analitik.mv_panel_aylik;
  REFRESH MATERIALIZED VIEW CONCURRENTLY public.mv_sube_aylik_doluluk;
END $$;

ANALYZE;
