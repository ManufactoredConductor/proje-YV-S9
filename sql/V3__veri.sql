-- V3: sentetik veri. Sabit setseed ile her kurulumda aynı veri üretilir.
-- Verinin "şimdi"si 2026-12-28 20:00'dir; sonrasındaki oturumlar gelecek kabul edilir.
-- Tetikleyiciler V5'te geldiği için rezervasyonlar zaman sırasıyla, aynı iş kurallarıyla
-- bir olay döngüsünde üretilir (bölüm 6).
SET timezone = 'Europe/Istanbul';
DO $$ BEGIN PERFORM setseed(0.61); END $$;

-- 1. Şube ve salon (19 ve 20 numaralı şubelerin hiç hareketi yoktur)
INSERT INTO sube (ad, il, acilis_tarihi)
SELECT s.ad, s.il, date '2019-03-01' + (s.no * 120)::int
FROM unnest(
  ARRAY['Meydan','Beşirli','Yomra','Akçaabat','Of','Atakum','İlkadım','Altınordu','Ünye','Merkez Giresun',
        'Bulancak','Merkez Rize','Çayeli','Kadıköy','Beşiktaş','Çankaya','Bornova','Nilüfer','Sürmene','Araklı'],
  ARRAY['Trabzon','Trabzon','Trabzon','Trabzon','Trabzon','Samsun','Samsun','Ordu','Ordu','Giresun',
        'Giresun','Rize','Rize','İstanbul','İstanbul','Ankara','İzmir','Bursa','Trabzon','Trabzon']
) WITH ORDINALITY AS s(ad, il, no) ORDER BY s.no;

INSERT INTO salon (sube_id, salon_no, ad, kapasite)
SELECT sube_id, n, (ARRAY['Stüdyo A','Stüdyo B'])[n], 12 + 4 * n
FROM sube CROSS JOIN generate_series(1, 2) AS n;

-- 2. Kişi, üye (1-600), eğitmen (596-625; 596-600 hem üye hem eğitmendir)
INSERT INTO kisi (ad, soyad, eposta, dogum_tarihi)
SELECT x.ad, x.soyad,
       CASE WHEN i % 11 <> 0 THEN 'kisi' || i || '@ornek.example' END,
       CASE WHEN i % 17 <> 0 THEN date '1965-01-01' + floor(random() * 15000)::int END
FROM (
  SELECT i,
    (ARRAY['Ada','Ahmet','Ali','Aslı','Ayşe','Barış','Berk','Burcu','Can','Ceren','Çağla','Deniz','Derya','Ece',
           'Efe','Elif','Emre','Esra','Fatma','Gizem','Hakan','İrem','Kaan','Kerem','Leyla','Mehmet','Merve','Murat',
           'Nehir','Onur','Özge','Pelin','Selin','Serkan','Şule','Tolga','Umut','Yasemin','Yiğit','Zeynep']
    )[1 + floor(random() * 40)::int] AS ad,
    (ARRAY['Acar','Akın','Aksoy','Arslan','Aydın','Bulut','Çelik','Çetin','Demir','Doğan','Erdem','Güler','Güneş',
           'Işık','Kaya','Keskin','Kılıç','Koç','Kurt','Öztürk','Polat','Sarı','Şahin','Şen','Tekin','Toprak','Uçar',
           'Yalçın','Yıldız','Yılmaz'])[1 + floor(random() * 30)::int] AS soyad
  FROM generate_series(1, 625) AS i
) AS x ORDER BY i;

INSERT INTO kisi_telefon (kisi_id, telefon)
SELECT kisi_id, '+90555' || lpad((kisi_id * 10 + n)::text, 7, '0')
FROM kisi CROSS JOIN generate_series(1, 2) AS n
WHERE n = 1 AND kisi_id % 13 <> 0 OR n = 2 AND kisi_id % 7 = 0;

-- Tavsiye eden her zaman daha önce kaydolmuş üyedir: zincir döngüsüzdür. 1-6 derin bir zincirdir.
INSERT INTO uye (uye_id, kayit_tarihi, tavsiye_eden_uye_id)
SELECT i, date '2025-07-01' + (i * 535 / 600),
       CASE WHEN i BETWEEN 2 AND 6 THEN i - 1
            WHEN i > 6 AND random() < 0.45 THEN 1 + floor(random() * (i - 1))::int END
FROM generate_series(1, 600) AS i;

INSERT INTO egitmen (egitmen_id, ise_baslama_tarihi)
SELECT i, date '2020-01-01' + (i - 596) * 45 FROM generate_series(596, 625) AS i;

-- 3. Paketler ve ücret geçmişi (2026 başında ve ortasında zam)
INSERT INTO uyelik_paketi (ad, kapsam, sure_ay, aktif)
SELECT t.tur || CASE k.kapsam WHEN 'tek_sube' THEN ' Tek Şube ' ELSE ' Tüm Şubeler ' END || a.ay || ' Ay',
       k.kapsam, a.ay, NOT (t.tur = 'Gündüz' AND a.ay = 12)
FROM (VALUES (1, 'Standart'), (2, 'Öğrenci'), (3, 'Gündüz')) AS t(no, tur)
CROSS JOIN (VALUES (1, 'tek_sube'), (2, 'tum_subeler')) AS k(no, kapsam)
CROSS JOIN unnest(ARRAY[1, 3, 6, 12]) AS a(ay)
WHERE NOT (t.tur = 'Gündüz' AND k.kapsam = 'tum_subeler')
ORDER BY t.no, k.no, a.ay;

INSERT INTO paket_ucreti (paket_id, baslangic_tarihi, bitis_tarihi, ucret)
SELECT p.paket_id, d.bas, d.bit,
       round(1200 * p.sure_ay * (1 - p.sure_ay * 0.02) * d.carpan
             * CASE p.kapsam WHEN 'tum_subeler' THEN 1.5 ELSE 1 END
             * CASE split_part(p.ad, ' ', 1) WHEN 'Standart' THEN 1 WHEN 'Öğrenci' THEN 0.75 ELSE 0.6 END, -1)
FROM uyelik_paketi AS p
CROSS JOIN (VALUES (date '2025-01-01', date '2025-12-31', 1.00),
                   (date '2026-01-01', date '2026-06-30', 1.25),
                   (date '2026-07-01', NULL,              1.45)) AS d(bas, bit, carpan);

-- 4. Üyelikler ve dondurmalar (581-590 numaralı üyelerin hiç üyeliği yoktur)
DO $$
DECLARE
  u        record;
  v_bas    date;
  v_bit    date;
  v_paket  int;
  v_ay     int;
  v_sube   int;
  v_id     int;
  v_gun    int;
  v_don    date;
  v_sira   int;
BEGIN
  FOR u IN SELECT uye_id, kayit_tarihi FROM uye WHERE uye_id NOT BETWEEN 581 AND 590 ORDER BY uye_id LOOP
    v_bas  := u.kayit_tarihi + floor(random() * 5)::int;
    v_sube := 1 + floor(18 * random() ^ 2)::int;
    LOOP
      EXIT WHEN v_bas > date '2026-12-27';
      v_paket := 1 + floor(random() * 19)::int;                 -- 20 numaralı paket hiç satılmaz
      SELECT sure_ay INTO v_ay FROM uyelik_paketi WHERE paket_id = v_paket;
      v_bit := (v_bas + make_interval(months => v_ay))::date - 1;
      INSERT INTO uyelik (uye_id, paket_id, sube_id, satis_tarihi, baslangic_tarihi, bitis_tarihi)
      VALUES (u.uye_id, v_paket, v_sube, greatest(u.kayit_tarihi, v_bas - 3), v_bas, v_bit)
      RETURNING uyelik_id INTO v_id;

      IF v_ay >= 3 AND random() < 0.25 THEN
        v_don := v_bas + 15;
        FOR v_sira IN 1 .. 1 + (random() < 0.4)::int LOOP
          -- Her 10. üyelikte tek seferde tam 30 gün (sınır değer), diğerlerinde en çok 15 gün
          v_gun := CASE WHEN v_id % 10 = 0 THEN 30 ELSE 5 + floor(random() * 11)::int END;
          EXIT WHEN v_don + v_gun > date '2026-12-28' OR (v_id % 10 = 0 AND v_sira = 2);
          INSERT INTO uyelik_dondurma VALUES (v_id, v_sira, v_don, v_don + v_gun - 1);
          v_bit := v_bit + v_gun;
          v_don := v_don + v_gun + 20;
        END LOOP;
        UPDATE uyelik SET bitis_tarihi = v_bit WHERE uyelik_id = v_id;
      END IF;

      EXIT WHEN random() < 0.25;                                -- yenilemeyen üye
      v_bas := v_bit + 1 + CASE WHEN random() < 0.6 THEN 0 ELSE floor(random() * 40)::int END;
    END LOOP;
  END LOOP;
END $$;

-- 5. Branş, eğitmen yetkisi, ders ve oturumlar
INSERT INTO brans (ad, aciklama)
SELECT ad, CASE WHEN no % 4 <> 0 THEN ad || ' temelli grup çalışmaları' END
FROM unnest(ARRAY['Pilates','Yoga','Spinning','Zumba','CrossFit','Kickboks','Boks','TRX','HIIT','Step Aerobik',
                  'Barre','Esneme','Fonksiyonel Antrenman','Karın Kalça','Modern Dans','Meditasyon','Halter',
                  'Aikido','Kürek','Capoeira']) WITH ORDINALITY AS b(ad, no) ORDER BY no;

-- Her branşta en az bir tek ve bir çift numaralı eğitmen vardır; 625 numaralı eğitmenin yetkisi yoktur
INSERT INTO egitmen_brans (egitmen_id, brans_id, yetki_tarihi)
SELECT DISTINCT e.egitmen_id, b.brans_id, e.ise_baslama_tarihi + 30
FROM brans AS b
CROSS JOIN generate_series(0, 2) AS k
JOIN egitmen AS e ON e.egitmen_id = 596 + (b.brans_id * 2 + k * 7) % 29;

-- Capoeira (20) için henüz ders açılmamıştır
INSERT INTO grup_dersi (brans_id, ad, seviye)
SELECT b.brans_id,
       b.ad || CASE s.seviye WHEN 'baslangic' THEN ' Başlangıç' WHEN 'orta' THEN ' Orta' ELSE ' İleri' END, s.seviye
FROM brans AS b JOIN (VALUES (1, 'baslangic'), (2, 'orta'), (3, 'ileri')) AS s(no, seviye)
  ON s.no = 1 OR s.no = 2 AND b.brans_id <= 10 OR s.no = 3 AND b.brans_id <= 3
WHERE b.brans_id < 20 ORDER BY b.brans_id, s.no;

-- Pazar dışında her gün 3 saat dilimi, her dilimde 2 paralel oturum. Paralel oturumlardan biri tek,
-- diğeri çift numaralı şube ve eğitmenle açılır; böylece çakışma oluşmaz.
INSERT INTO ders_oturumu (ders_id, brans_id, egitmen_id, sube_id, salon_no, baslangic, bitis, kontenjan)
SELECT d.ders_id, d.brans_id, e.egitmen_id, x.sube_id, x.salon_no,
       x.baslangic, x.baslangic + make_interval(mins => x.sure), x.kontenjan
FROM (
  SELECT g + make_time(saat, 0, 0) AS baslangic, saat, p,
         1 + floor(random() ^ 1.4 * 32)::int AS ders_id,
         2 * floor(random() ^ 2 * 9)::int + p AS sube_id,
         1 + floor(random() * 2)::int AS salon_no,
         (ARRAY[45, 60, 60, 90])[1 + floor(random() * 4)::int] AS sure,
         5 + floor(random() * 6)::int AS kontenjan,
         random() AS r
  FROM generate_series(timestamp '2026-01-02', timestamp '2027-01-31', interval '1 day') AS g
  CROSS JOIN unnest(ARRAY[9, 18, 20]) AS saat
  CROSS JOIN generate_series(1, 2) AS p
  WHERE extract(isodow FROM g) < 7
) AS x
JOIN grup_dersi AS d USING (ders_id)
CROSS JOIN LATERAL (
  SELECT eb.egitmen_id FROM egitmen_brans AS eb
  WHERE eb.brans_id = d.brans_id AND eb.egitmen_id % 2 = x.p % 2
  ORDER BY md5(eb.egitmen_id || '-' || x.r) LIMIT 1
) AS e
ORDER BY x.baslangic, x.p;

-- 6. Rezervasyonlar: talep, iptal ve yoklama olayları zaman sırasıyla işlenir
CREATE TEMP TABLE aday AS
SELECT oturum_id, uye_id, baslangic, talep,
       talep + (baslangic - talep) * random() AS iptal, random() AS r_iptal, random() AS r_yoklama
FROM (
  SELECT o.oturum_id, o.baslangic, u.uye_id,
         date_trunc('second', o.baslangic - interval '2 hours' - interval '14 days' * random() ^ 2) AS talep,
         row_number() OVER (PARTITION BY o.oturum_id ORDER BY md5(o.oturum_id || '-' || u.uye_id)) AS n,
         3 + (o.oturum_id * 7) % 13 AS istek, u.uyelik_id, u.baslangic_tarihi
  FROM ders_oturumu AS o
  JOIN uyelik AS u ON o.baslangic::date BETWEEN u.baslangic_tarihi AND u.bitis_tarihi
  JOIN uyelik_paketi AS p ON p.paket_id = u.paket_id AND (p.kapsam = 'tum_subeler' OR u.sube_id = o.sube_id)
  WHERE u.uye_id % 40 <> 7                                      -- hiç rezervasyon yapmayan üyeler
) AS x
WHERE n <= istek AND talep < timestamptz '2026-12-28 20:00' AND talep::date >= baslangic_tarihi
  AND NOT EXISTS (SELECT FROM uyelik_dondurma AS d WHERE d.uyelik_id = x.uyelik_id
                  AND (x.baslangic::date BETWEEN d.baslangic_tarihi AND d.bitis_tarihi
                       OR x.talep::date BETWEEN d.baslangic_tarihi AND d.bitis_tarihi));

CREATE TEMP TABLE ceza (uye_id int, zaman timestamptz);
CREATE INDEX ON ceza (uye_id, zaman);

DO $$
DECLARE
  v_simdi constant timestamptz := '2026-12-28 20:00';
  e       record;
  v_durum text;
  v_dolu  int;
  v_kont  int;
  v_sira  int;
BEGIN
  FOR e IN
    SELECT talep AS zaman, 1 AS tur, oturum_id, uye_id, baslangic, 0::float8 AS r FROM aday
    UNION ALL
    SELECT date_trunc('second', iptal), 2, oturum_id, uye_id, baslangic, 0 FROM aday
    WHERE r_iptal < 0.18 AND iptal < v_simdi AND iptal > talep + interval '1 minute'
    UNION ALL
    SELECT baslangic, 3, oturum_id, uye_id, baslangic, r_yoklama FROM aday WHERE baslangic < v_simdi
    ORDER BY zaman, tur, oturum_id, uye_id
  LOOP
    SELECT durum INTO v_durum FROM rezervasyon WHERE uye_id = e.uye_id AND oturum_id = e.oturum_id;

    IF e.tur = 1 THEN
      -- İK-03: son 7 gün içinde, 30 günde 3. cezaya ulaşan üye rezervasyon yapamaz
      CONTINUE WHEN EXISTS (
        SELECT FROM ceza AS c WHERE c.uye_id = e.uye_id AND c.zaman > e.zaman - interval '7 days'
          AND (SELECT count(*) FROM ceza AS c2 WHERE c2.uye_id = c.uye_id
               AND c2.zaman > c.zaman - interval '30 days' AND c2.zaman <= c.zaman) >= 3);
      -- İK-02: kontenjan doluysa bekleme listesi
      SELECT kontenjan INTO v_kont FROM ders_oturumu WHERE oturum_id = e.oturum_id;
      SELECT count(*) FILTER (WHERE durum IN ('kayitli', 'katildi', 'gelmedi')), coalesce(max(sira_no), 0) + 1
        INTO v_dolu, v_sira FROM rezervasyon WHERE oturum_id = e.oturum_id;
      INSERT INTO rezervasyon (uye_id, oturum_id, durum, sira_no, talep_zamani)
      VALUES (e.uye_id, e.oturum_id,
              CASE WHEN v_dolu < v_kont THEN 'kayitli' ELSE 'beklemede' END,
              CASE WHEN v_dolu < v_kont THEN NULL ELSE v_sira END, e.zaman);

    ELSIF e.tur = 2 AND v_durum IN ('kayitli', 'beklemede') THEN
      UPDATE rezervasyon SET durum = 'iptal', iptal_zamani = e.zaman
      WHERE uye_id = e.uye_id AND oturum_id = e.oturum_id;
      IF v_durum = 'kayitli' THEN
        IF e.zaman > e.baslangic - interval '2 hours' THEN
          INSERT INTO ceza VALUES (e.uye_id, e.zaman);
        END IF;
        UPDATE rezervasyon SET durum = 'kayitli', sira_no = NULL
        WHERE oturum_id = e.oturum_id AND durum = 'beklemede'
          AND sira_no = (SELECT min(sira_no) FROM rezervasyon
                         WHERE oturum_id = e.oturum_id AND durum = 'beklemede');
      END IF;

    ELSIF e.tur = 3 AND v_durum = 'kayitli' THEN
      -- Her 25. üye sık sık derse gelmez
      IF e.r < (CASE WHEN e.uye_id % 25 = 0 THEN 0.6 ELSE 0.06 END) THEN
        UPDATE rezervasyon SET durum = 'gelmedi' WHERE uye_id = e.uye_id AND oturum_id = e.oturum_id;
        INSERT INTO ceza VALUES (e.uye_id, e.zaman);
      ELSE
        UPDATE rezervasyon SET durum = 'katildi' WHERE uye_id = e.uye_id AND oturum_id = e.oturum_id;
      END IF;
    END IF;
  END LOOP;
END $$;

-- 7. Turnike: derse katılanlar oturumdan önce geçer; ayrıca derssiz salon kullanımı
INSERT INTO turnike_girisi (uye_id, sube_id, giris_zamani)
SELECT uye_id, sube_id, zaman FROM (
  SELECT r.uye_id, o.sube_id, o.baslangic - make_interval(mins => 5 + floor(random() * 25)::int) AS zaman
  FROM rezervasyon AS r JOIN ders_oturumu AS o USING (oturum_id) WHERE r.durum = 'katildi'
  UNION ALL
  SELECT u.uye_id, CASE p.kapsam WHEN 'tek_sube' THEN u.sube_id ELSE 1 + floor(random() * 18)::int END,
         g + make_interval(mins => 420 + floor(random() * 840)::int)
  FROM uyelik AS u JOIN uyelik_paketi AS p USING (paket_id)
  CROSS JOIN LATERAL generate_series(u.baslangic_tarihi::timestamptz,
                                     least(u.bitis_tarihi, date '2026-12-27')::timestamptz, interval '1 day') AS g
  WHERE random() < 0.05
    AND NOT EXISTS (SELECT FROM uyelik_dondurma AS d WHERE d.uyelik_id = u.uyelik_id
                    AND g::date BETWEEN d.baslangic_tarihi AND d.bitis_tarihi)
) AS x ORDER BY zaman, uye_id;

DROP TABLE aday, ceza;
ANALYZE;
