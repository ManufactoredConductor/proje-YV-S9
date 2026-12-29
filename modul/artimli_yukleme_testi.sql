-- Artımlı yüklemenin doğruluğunu sınar; transaction sonunda geri alınır.
\set ON_ERROR_STOP on
\encoding UTF8
SET timezone = 'Europe/Istanbul';
BEGIN;
DO $$
DECLARE
  v_once bigint; v_sayi bigint; v_uye int; v_oturum int;
BEGIN
  SELECT count(*) INTO v_once FROM analitik.olgu_rezervasyon;
  IF analitik.artimli_yukle() <> 0 THEN
    RAISE EXCEPTION USING ERRCODE = 'TF000', MESSAGE = 'M-1 BAŞARISIZ: değişiklik yokken satır yazıldı';
  END IF;
  RAISE NOTICE 'M-1 geçti: değişiklik yokken hiçbir satır yazılmadı';

  -- Kaynakta üç değişiklik: bir yeni kayıt, bir güncelleme, bir silme
  v_uye := uye_kaydet('Test', 'Yükleme', NULL, 5, 1, '2026-12-28');
  SELECT oturum_id INTO v_oturum FROM ders_oturumu WHERE baslangic > '2027-01-10' ORDER BY oturum_id LIMIT 1;
  INSERT INTO rezervasyon (uye_id, oturum_id, talep_zamani) VALUES (v_uye, v_oturum, '2026-12-28 21:00');
  UPDATE rezervasyon SET durum = 'gelmedi' WHERE (uye_id, oturum_id) =
    (SELECT uye_id, oturum_id FROM rezervasyon WHERE durum = 'katildi' ORDER BY oturum_id, uye_id LIMIT 1);
  DELETE FROM rezervasyon WHERE (uye_id, oturum_id) =
    (SELECT uye_id, oturum_id FROM rezervasyon WHERE durum = 'katildi' ORDER BY oturum_id DESC, uye_id LIMIT 1);

  v_sayi := analitik.artimli_yukle();
  IF v_sayi <> 3 THEN
    RAISE EXCEPTION USING ERRCODE = 'TF000', MESSAGE = format('M-2 BAŞARISIZ: 3 satır bekleniyordu, %s yazıldı', v_sayi);
  END IF;
  RAISE NOTICE 'M-2 geçti: ekleme, güncelleme ve silme tam 3 satır yazdı';

  IF analitik.artimli_yukle() <> 0 OR (SELECT count(*) FROM analitik.olgu_rezervasyon) <> v_once THEN
    RAISE EXCEPTION USING ERRCODE = 'TF000', MESSAGE = 'M-3 BAŞARISIZ: ikinci çalıştırma satır çoğalttı';
  END IF;
  RAISE NOTICE 'M-3 geçti: ikinci çalıştırma satır çoğaltmadı';

  IF EXISTS (TABLE analitik.v_kaynak_rezervasyon EXCEPT TABLE analitik.olgu_rezervasyon)
     OR EXISTS (TABLE analitik.olgu_rezervasyon EXCEPT TABLE analitik.v_kaynak_rezervasyon) THEN
    RAISE EXCEPTION USING ERRCODE = 'TF000', MESSAGE = 'M-4 BAŞARISIZ: olgu tablosu kaynakla aynı değil';
  END IF;
  RAISE NOTICE 'M-4 geçti: olgu tablosu işlemsel kaynakla birebir aynı';
END $$;
ROLLBACK;
