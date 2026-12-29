-- V5: fonksiyonlar, prosedür, tetikleyiciler
-- Hata kodları İK numarasını taşır (IK001 = İK-01). Zaman kuralları now() yerine satırın kendi
-- zamanını kullanır; böylece geçmiş veri ve testler de aynı kurallarla denetlenir.

CREATE FUNCTION yerel_gun(p_an timestamptz) RETURNS date
LANGUAGE sql IMMUTABLE AS $$ SELECT (p_an AT TIME ZONE 'Europe/Istanbul')::date $$;

-- İK-06: paketin verilen gündeki ücreti (yoksa NULL)
CREATE FUNCTION paket_ucreti_bul(p_paket_id int, p_gun date) RETURNS numeric
LANGUAGE sql STABLE AS $$
  SELECT ucret FROM paket_ucreti
  WHERE paket_id = p_paket_id AND p_gun >= baslangic_tarihi AND (bitis_tarihi IS NULL OR p_gun <= bitis_tarihi)
$$;

-- İK-06: açık ücret aralığını kapatır ve yenisini açar
CREATE PROCEDURE ucret_degistir(p_paket_id int, p_baslangic date, p_ucret numeric)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE paket_ucreti SET bitis_tarihi = p_baslangic - 1
  WHERE paket_id = p_paket_id AND bitis_tarihi IS NULL AND baslangic_tarihi < p_baslangic;
  IF NOT FOUND THEN
    RAISE EXCEPTION USING ERRCODE = 'IK006',
      MESSAGE = format('Paket %s için %s tarihinden önce başlamış açık ücret yok', p_paket_id, p_baslangic);
  END IF;
  INSERT INTO paket_ucreti (paket_id, baslangic_tarihi, ucret) VALUES (p_paket_id, p_baslangic, p_ucret);
END $$;

-- Çok adımlı iş: yeni üyenin kişi, üye ve üyelik kaydı. Bir adım hata verirse hiçbiri kalmaz.
CREATE FUNCTION uye_kaydet(p_ad text, p_soyad text, p_eposta text, p_paket_id int, p_sube_id int,
                           p_tarih date, p_tavsiye_eden int DEFAULT NULL) RETURNS int
LANGUAGE plpgsql AS $$
DECLARE v_id int;
BEGIN
  INSERT INTO kisi (ad, soyad, eposta) VALUES (p_ad, p_soyad, p_eposta) RETURNING kisi_id INTO v_id;
  INSERT INTO uye (uye_id, kayit_tarihi, tavsiye_eden_uye_id) VALUES (v_id, p_tarih, p_tavsiye_eden);
  INSERT INTO uyelik (uye_id, paket_id, sube_id, satis_tarihi, baslangic_tarihi)
  VALUES (v_id, p_paket_id, p_sube_id, p_tarih, p_tarih);
  RETURN v_id;
END $$;

-- İK-01 ve İK-05: üyenin o gün geçerli, dondurulmamış ve şubeyi kapsayan üyeliği olmalı.
-- p_sube_id NULL ise kapsam aranmaz.
CREATE FUNCTION uyelik_denetle(p_uye_id int, p_sube_id int, p_gun date) RETURNS void
LANGUAGE plpgsql STABLE AS $$
DECLARE v_uyelik_id int;
BEGIN
  SELECT u.uyelik_id INTO v_uyelik_id
  FROM uyelik AS u JOIN uyelik_paketi AS p USING (paket_id)
  WHERE u.uye_id = p_uye_id AND p_gun BETWEEN u.baslangic_tarihi AND u.bitis_tarihi
    AND (p_sube_id IS NULL OR p.kapsam = 'tum_subeler' OR u.sube_id = p_sube_id);
  IF NOT FOUND THEN
    RAISE EXCEPTION USING ERRCODE = 'IK001',
      MESSAGE = format('Üye %s için %s gününde geçerli üyelik yok (şube %s)', p_uye_id, p_gun, coalesce(p_sube_id::text, '-'));
  END IF;
  IF EXISTS (SELECT FROM uyelik_dondurma
             WHERE uyelik_id = v_uyelik_id AND p_gun BETWEEN baslangic_tarihi AND bitis_tarihi) THEN
    RAISE EXCEPTION USING ERRCODE = 'IK005',
      MESSAGE = format('Üyelik %s, %s gününde dondurulmuş', v_uyelik_id, p_gun);
  END IF;
END $$;

-- İK-03: verilen anda süren engelin bitişi (engel yoksa NULL)
CREATE FUNCTION ceza_engeli_bitisi(p_uye_id int, p_an timestamptz) RETURNS timestamptz
LANGUAGE sql STABLE AS $$
  SELECT max(c.ceza_zamani) + interval '7 days'
  FROM v_ceza AS c
  WHERE c.uye_id = p_uye_id AND c.ceza_zamani <= p_an AND c.ceza_zamani > p_an - interval '7 days'
    AND (SELECT count(*) FROM v_ceza AS c2 WHERE c2.uye_id = c.uye_id
         AND c2.ceza_zamani > c.ceza_zamani - interval '30 days' AND c2.ceza_zamani <= c.ceza_zamani) >= 3
$$;

-- ---------- Üyelik ve dondurma ----------

-- Türetilmiş alan: bitiş = başlangıç + paket süresi + dondurulan gün. Elle yazılan değer yok sayılır.
CREATE FUNCTION tgf_uyelik_bitis() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF paket_ucreti_bul(NEW.paket_id, NEW.satis_tarihi) IS NULL THEN
    RAISE EXCEPTION USING ERRCODE = 'IK006',
      MESSAGE = format('Paket %s için %s tarihinde geçerli ücret yok', NEW.paket_id, NEW.satis_tarihi);
  END IF;
  SELECT (NEW.baslangic_tarihi + make_interval(months => p.sure_ay))::date - 1
         + (SELECT coalesce(sum(d.bitis_tarihi - d.baslangic_tarihi + 1), 0)::int
            FROM uyelik_dondurma AS d WHERE d.uyelik_id = NEW.uyelik_id)
    INTO NEW.bitis_tarihi FROM uyelik_paketi AS p WHERE p.paket_id = NEW.paket_id;
  RETURN NEW;
END $$;
CREATE TRIGGER tg_uyelik_bitis BEFORE INSERT OR UPDATE ON uyelik
FOR EACH ROW EXECUTE FUNCTION tgf_uyelik_bitis();

-- İK-05 (takvim yılında en çok 30 gün) ve İK-16 (üyelik süresi içinde)
CREATE FUNCTION tgf_dondurma_denetle() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
  v_uyelik uyelik%ROWTYPE;
  v_yil    int;
  v_gun    int;
BEGIN
  SELECT * INTO v_uyelik FROM uyelik WHERE uyelik_id = NEW.uyelik_id FOR UPDATE;
  IF NOT FOUND THEN RETURN NEW; END IF;                          -- hatayı yabancı anahtar verir
  IF NEW.baslangic_tarihi < v_uyelik.baslangic_tarihi OR NEW.bitis_tarihi > v_uyelik.bitis_tarihi THEN
    RAISE EXCEPTION USING ERRCODE = 'IK016',
      MESSAGE = format('Dondurma, üyelik %s süresinin dışında', NEW.uyelik_id);
  END IF;
  SELECT extract(year FROM g), count(*) INTO v_yil, v_gun
  FROM (SELECT baslangic_tarihi, bitis_tarihi FROM uyelik_dondurma
        WHERE uyelik_id = NEW.uyelik_id AND NOT (TG_OP = 'UPDATE' AND uyelik_id = OLD.uyelik_id AND sira_no = OLD.sira_no)
        UNION ALL SELECT NEW.baslangic_tarihi, NEW.bitis_tarihi) AS d
  CROSS JOIN LATERAL generate_series(d.baslangic_tarihi, d.bitis_tarihi, interval '1 day') AS g
  GROUP BY 1 HAVING count(*) > 30 LIMIT 1;
  IF FOUND THEN
    RAISE EXCEPTION USING ERRCODE = 'IK005',
      MESSAGE = format('Üyelik %s, %s yılında %s gün dondurulmuş olurdu (en çok 30)', NEW.uyelik_id, v_yil, v_gun);
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER tg_dondurma_denetle BEFORE INSERT OR UPDATE ON uyelik_dondurma
FOR EACH ROW EXECUTE FUNCTION tgf_dondurma_denetle();

-- Dondurma değişince üyelik satırına dokunulur; bitişi tg_uyelik_bitis yeniden hesaplar
CREATE FUNCTION tgf_dondurma_uzat() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  UPDATE uyelik SET bitis_tarihi = bitis_tarihi WHERE uyelik_id IN (OLD.uyelik_id, NEW.uyelik_id);
  RETURN NULL;
END $$;
CREATE TRIGGER tg_dondurma_uzat AFTER INSERT OR UPDATE OR DELETE ON uyelik_dondurma
FOR EACH ROW EXECUTE FUNCTION tgf_dondurma_uzat();

-- ---------- Turnike ----------
CREATE FUNCTION tgf_turnike_uyelik() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  PERFORM uyelik_denetle(NEW.uye_id, NEW.sube_id, yerel_gun(NEW.giris_zamani));
  RETURN NEW;
END $$;
CREATE TRIGGER tg_turnike_uyelik BEFORE INSERT OR UPDATE ON turnike_girisi
FOR EACH ROW EXECUTE FUNCTION tgf_turnike_uyelik();

-- ---------- Rezervasyon ----------

-- Yeni istek: üyelik, ceza ve zaman denetimi; durum ve sıra numarasını tetikleyici belirler
CREATE FUNCTION tgf_rezervasyon_ekle() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
  v_oturum ders_oturumu%ROWTYPE;
  v_dolu   int;
  v_sira   int;
  v_engel  timestamptz;
BEGIN
  -- Aynı oturuma gelen eşzamanlı istekler bu kilitte sıraya girer; kontenjan aşılamaz
  SELECT * INTO v_oturum FROM ders_oturumu WHERE oturum_id = NEW.oturum_id FOR UPDATE;
  IF NOT FOUND THEN RETURN NEW; END IF;                          -- hatayı yabancı anahtar verir
  IF NEW.talep_zamani >= v_oturum.baslangic THEN
    RAISE EXCEPTION USING ERRCODE = 'IK018', MESSAGE = format('Oturum %s başlamış, rezervasyon yapılamaz', NEW.oturum_id);
  END IF;
  PERFORM uyelik_denetle(NEW.uye_id, NULL, yerel_gun(NEW.talep_zamani));
  PERFORM uyelik_denetle(NEW.uye_id, v_oturum.sube_id, yerel_gun(v_oturum.baslangic));
  v_engel := ceza_engeli_bitisi(NEW.uye_id, NEW.talep_zamani);
  IF v_engel IS NOT NULL THEN
    RAISE EXCEPTION USING ERRCODE = 'IK003',
      MESSAGE = format('Üye %s, 30 günde 3 ceza nedeniyle %s anına kadar engelli', NEW.uye_id, v_engel);
  END IF;

  SELECT count(*) FILTER (WHERE durum IN ('kayitli', 'katildi', 'gelmedi')), coalesce(max(sira_no), 0) + 1
    INTO v_dolu, v_sira FROM rezervasyon WHERE oturum_id = NEW.oturum_id;
  NEW.iptal_zamani := NULL;
  IF v_dolu < v_oturum.kontenjan THEN
    NEW.durum := 'kayitli';   NEW.sira_no := NULL;
  ELSE
    NEW.durum := 'beklemede'; NEW.sira_no := v_sira;
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER tg_rezervasyon_ekle BEFORE INSERT ON rezervasyon
FOR EACH ROW EXECUTE FUNCTION tgf_rezervasyon_ekle();

-- Değişiklik: iptal zamanı, iptalden dönüş yasağı, kontenjanın elle aşılamaması
CREATE FUNCTION tgf_rezervasyon_degistir() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
  v_oturum ders_oturumu%ROWTYPE;
BEGIN
  IF (NEW.uye_id, NEW.oturum_id) IS DISTINCT FROM (OLD.uye_id, OLD.oturum_id)
     OR OLD.durum = 'iptal' AND NEW.durum <> 'iptal' THEN
    RAISE EXCEPTION USING ERRCODE = 'IK011', MESSAGE = 'Rezervasyon başka üyeye ya da oturuma taşınamaz, iptal geri alınamaz';
  END IF;
  SELECT * INTO v_oturum FROM ders_oturumu WHERE oturum_id = NEW.oturum_id FOR UPDATE;

  IF NEW.durum = 'iptal' THEN
    NEW.iptal_zamani := coalesce(NEW.iptal_zamani, now());
    IF NEW.iptal_zamani >= v_oturum.baslangic OR OLD.durum IN ('katildi', 'gelmedi') THEN
      RAISE EXCEPTION USING ERRCODE = 'IK018', MESSAGE = format('Oturum %s başladıktan sonra iptal edilemez', NEW.oturum_id);
    END IF;
  ELSIF OLD.durum = 'beklemede' AND NEW.durum <> 'beklemede' THEN
    -- Yer açılmadan ya da sıra atlanarak kayıt yapılamaz
    IF (SELECT count(*) FROM rezervasyon WHERE oturum_id = NEW.oturum_id
        AND durum IN ('kayitli', 'katildi', 'gelmedi')) >= v_oturum.kontenjan
       OR EXISTS (SELECT FROM rezervasyon WHERE oturum_id = NEW.oturum_id
                  AND durum = 'beklemede' AND sira_no < OLD.sira_no) THEN
      RAISE EXCEPTION USING ERRCODE = 'IK002', MESSAGE = format('Oturum %s dolu ya da sırada başka üye var', NEW.oturum_id);
    END IF;
  ELSIF OLD.durum <> 'beklemede' AND NEW.durum = 'beklemede' THEN
    RAISE EXCEPTION USING ERRCODE = 'IK002', MESSAGE = 'Kaydı kesinleşen üye bekleme listesine alınamaz';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER tg_rezervasyon_degistir BEFORE UPDATE ON rezervasyon
FOR EACH ROW EXECUTE FUNCTION tgf_rezervasyon_degistir();

-- İK-02: boş yer oldukça bekleme listesinin başındaki üyeyi kaydeder. Oturum başladıysa bir şey yapmaz.
CREATE FUNCTION bekleyeni_kaydet(p_oturum_id int, p_an timestamptz) RETURNS void LANGUAGE plpgsql AS $$
DECLARE
  v_oturum ders_oturumu%ROWTYPE;
  v_bos    int;
BEGIN
  SELECT * INTO v_oturum FROM ders_oturumu WHERE oturum_id = p_oturum_id FOR UPDATE;
  IF NOT FOUND OR p_an >= v_oturum.baslangic THEN RETURN; END IF;
  SELECT v_oturum.kontenjan - count(*) INTO v_bos FROM rezervasyon
  WHERE oturum_id = p_oturum_id AND durum IN ('kayitli', 'katildi', 'gelmedi');
  FOR i IN 1 .. v_bos LOOP
    UPDATE rezervasyon SET durum = 'kayitli', sira_no = NULL
    WHERE oturum_id = p_oturum_id AND durum = 'beklemede'
      AND sira_no = (SELECT min(sira_no) FROM rezervasyon WHERE oturum_id = p_oturum_id AND durum = 'beklemede');
    EXIT WHEN NOT FOUND;
  END LOOP;
END $$;

-- Silinen satırın kendi zamanı olmadığı için DELETE'te ve kontenjan artışında now() kullanılır
CREATE FUNCTION tgf_rezervasyon_yer_acildi() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  PERFORM bekleyeni_kaydet(OLD.oturum_id, CASE TG_OP WHEN 'UPDATE' THEN NEW.iptal_zamani ELSE now() END);
  RETURN NULL;
END $$;
CREATE TRIGGER tg_rezervasyon_iptal AFTER UPDATE ON rezervasyon
FOR EACH ROW WHEN (OLD.durum = 'kayitli' AND NEW.durum = 'iptal') EXECUTE FUNCTION tgf_rezervasyon_yer_acildi();
CREATE TRIGGER tg_rezervasyon_sil AFTER DELETE ON rezervasyon
FOR EACH ROW WHEN (OLD.durum = 'kayitli') EXECUTE FUNCTION tgf_rezervasyon_yer_acildi();

-- Kontenjan kayıtlı sayısının altına indirilemez; artarsa bekleyenler kaydedilir
CREATE FUNCTION tgf_oturum_kontenjan() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF (SELECT count(*) FROM rezervasyon WHERE oturum_id = NEW.oturum_id
      AND durum IN ('kayitli', 'katildi', 'gelmedi')) > NEW.kontenjan THEN
    RAISE EXCEPTION USING ERRCODE = 'IK002', MESSAGE = format('Oturum %s için kontenjan kayıtlı sayısının altına inemez', NEW.oturum_id);
  END IF;
  PERFORM bekleyeni_kaydet(NEW.oturum_id, now());
  RETURN NULL;
END $$;
CREATE TRIGGER tg_oturum_kontenjan AFTER UPDATE OF kontenjan ON ders_oturumu
FOR EACH ROW WHEN (OLD.kontenjan <> NEW.kontenjan) EXECUTE FUNCTION tgf_oturum_kontenjan();

-- ---------- Kişi ve tavsiye ----------

-- İK-13: tavsiye edenden yukarı çıkan zincirde üyenin kendisi bulunamaz (kendini tavsiyeyi CHECK engeller)
CREATE FUNCTION tgf_tavsiye_dongu() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('uye.tavsiye'));       -- eşzamanlı iki değişiklik birlikte döngü kuramaz
  IF EXISTS (
    WITH RECURSIVE ust AS (
      SELECT uye_id, tavsiye_eden_uye_id FROM uye WHERE uye_id = NEW.tavsiye_eden_uye_id
      UNION
      SELECT u.uye_id, u.tavsiye_eden_uye_id FROM uye AS u JOIN ust ON u.uye_id = ust.tavsiye_eden_uye_id)
    SELECT FROM ust WHERE uye_id = NEW.uye_id) THEN
    RAISE EXCEPTION USING ERRCODE = 'IK013',
      MESSAGE = format('Üye %s, kendi tavsiye zincirindeki %s tarafından tavsiye edilemez', NEW.uye_id, NEW.tavsiye_eden_uye_id);
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER tg_uye_tavsiye_dongu BEFORE INSERT OR UPDATE OF tavsiye_eden_uye_id ON uye
FOR EACH ROW WHEN (NEW.tavsiye_eden_uye_id <> NEW.uye_id) EXECUTE FUNCTION tgf_tavsiye_dongu();

-- İK-17: tam katılım. Kişi ile alt tipi ayrı komutlarla eklendiği için denetim COMMIT'e ertelenir.
CREATE FUNCTION tgf_kisi_alt_tip() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_id int;
BEGIN
  v_id := CASE TG_TABLE_NAME WHEN 'kisi' THEN (to_jsonb(NEW) ->> 'kisi_id')::int
                             WHEN 'uye' THEN (to_jsonb(OLD) ->> 'uye_id')::int
                             ELSE (to_jsonb(OLD) ->> 'egitmen_id')::int END;
  IF EXISTS (SELECT FROM kisi WHERE kisi_id = v_id)
     AND NOT EXISTS (SELECT FROM uye WHERE uye_id = v_id)
     AND NOT EXISTS (SELECT FROM egitmen WHERE egitmen_id = v_id) THEN
    RAISE EXCEPTION USING ERRCODE = 'IK017', MESSAGE = format('Kişi %s ne üye ne eğitmen', v_id);
  END IF;
  RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER tg_kisi_alt_tip AFTER INSERT ON kisi
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tgf_kisi_alt_tip();
CREATE CONSTRAINT TRIGGER tg_uye_alt_tip AFTER DELETE OR UPDATE ON uye
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tgf_kisi_alt_tip();
CREATE CONSTRAINT TRIGGER tg_egitmen_alt_tip AFTER DELETE OR UPDATE ON egitmen
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tgf_kisi_alt_tip();

-- ---------- Denetim izi (İK-07) ----------
CREATE FUNCTION tgf_denetim_izi() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO denetim_izi (tablo_adi, islem, eski_deger, yeni_deger)
  VALUES (TG_TABLE_NAME, TG_OP,
          CASE WHEN TG_OP <> 'INSERT' THEN to_jsonb(OLD) END,
          CASE WHEN TG_OP <> 'DELETE' THEN to_jsonb(NEW) END);
  RETURN NULL;
END $$;
CREATE TRIGGER tg_denetim AFTER INSERT OR UPDATE OR DELETE ON uyelik
FOR EACH ROW EXECUTE FUNCTION tgf_denetim_izi();
CREATE TRIGGER tg_denetim AFTER INSERT OR UPDATE OR DELETE ON rezervasyon
FOR EACH ROW EXECUTE FUNCTION tgf_denetim_izi();
CREATE TRIGGER tg_denetim AFTER INSERT OR UPDATE OR DELETE ON paket_ucreti
FOR EACH ROW EXECUTE FUNCTION tgf_denetim_izi();

-- ---------- Örnek işlemler: V3 verisi tetikleyicilerden önce yüklendiği için denetim izi boştur ----------
DO $$
DECLARE v record;
BEGIN
  -- Şubat 2027 zammı: Standart paketler
  FOR v IN SELECT paket_id, ucret FROM paket_ucreti JOIN uyelik_paketi USING (paket_id)
           WHERE bitis_tarihi IS NULL AND ad LIKE 'Standart%' ORDER BY paket_id LOOP
    CALL ucret_degistir(v.paket_id, '2027-02-01', round(v.ucret * 1.2, -1));
  END LOOP;
  -- 28 Aralık akşamı: bekleyeni olan iki oturumda birer iptal ve birer otomatik kayıt
  FOR v IN SELECT r.oturum_id, min(r.uye_id) FILTER (WHERE r.durum = 'kayitli') AS uye_id
           FROM rezervasyon AS r JOIN ders_oturumu AS o USING (oturum_id)
           WHERE o.baslangic >= '2026-12-29 09:00+03'
           GROUP BY r.oturum_id HAVING count(*) FILTER (WHERE r.durum = 'beklemede') > 0
           ORDER BY r.oturum_id LIMIT 2 LOOP
    UPDATE rezervasyon SET durum = 'iptal', iptal_zamani = '2026-12-28 20:30+03'
    WHERE oturum_id = v.oturum_id AND uye_id = v.uye_id;
  END LOOP;
  -- Üye kaydı ve dondurma
  PERFORM uye_kaydet('Defne', 'Aydın', 'defne@ornek.example', 6, 1, '2026-12-28', 1);
  INSERT INTO uyelik_dondurma
  SELECT max(uyelik_id), 1, date '2027-01-04', date '2027-01-10' FROM uyelik;
END $$;

REFRESH MATERIALIZED VIEW mv_sube_aylik_doluluk;
ANALYZE;
