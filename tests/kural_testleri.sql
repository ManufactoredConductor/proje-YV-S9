-- Kural testleri. Çalıştırma: psql -h localhost -U postgres -d spor_salonu -f tests/kural_testleri.sql
-- Tek transaction içinde çalışır ve geri alınır. Olumsuz test beklenen hata koduyla (ve kısıt adıyla)
-- denetlenir; ihlal kabul edilirse TF000 koduyla durur.
-- Tetikleyici hataları İK numarasını taşıyan kodla (IK001 ... IK018) beklenir.
\set ON_ERROR_STOP on
\encoding UTF8
SET timezone = 'Europe/Istanbul';
BEGIN;

-- Olumsuz test yardımcısı: komut, beklenen SQLSTATE ve kısıt adıyla reddedilmelidir.
-- Başka bir hata olduğu gibi yukarı iletilir ve testi durdurur (WHEN OTHERS yoktur).
CREATE FUNCTION pg_temp.reddedilmeli(p_test text, p_komut text, p_kod text, p_kisit text DEFAULT '') RETURNS void
LANGUAGE plpgsql AS $$
DECLARE v_kod text; v_kisit text;
BEGIN
  BEGIN
    EXECUTE p_komut;
    RAISE EXCEPTION USING ERRCODE = 'TF000', MESSAGE = p_test || ' BAŞARISIZ: kural ihlali kabul edildi';
  EXCEPTION
    WHEN unique_violation OR check_violation OR foreign_key_violation OR exclusion_violation
      OR with_check_option_violation OR SQLSTATE 'IK001' OR SQLSTATE 'IK002' OR SQLSTATE 'IK003'
      OR SQLSTATE 'IK005' OR SQLSTATE 'IK006' OR SQLSTATE 'IK011' OR SQLSTATE 'IK013'
      OR SQLSTATE 'IK016' OR SQLSTATE 'IK017' OR SQLSTATE 'IK018' THEN
      GET STACKED DIAGNOSTICS v_kod = RETURNED_SQLSTATE, v_kisit = CONSTRAINT_NAME;
  END;
  IF v_kod <> p_kod OR v_kisit <> p_kisit THEN
    RAISE EXCEPTION USING ERRCODE = 'TF000',
      MESSAGE = format('%s BAŞARISIZ: beklenen %s/%s, gelen %s/%s', p_test, p_kod, p_kisit, v_kod, v_kisit);
  END IF;
  RAISE NOTICE '% geçti: % %', p_test, p_kod, p_kisit;
END $$;

-- Olumlu test yardımcısı: komut hatasız çalışmalı ve tam p_satir satır etkilemelidir.
CREATE FUNCTION pg_temp.kabul_edilmeli(p_test text, p_komut text, p_satir int DEFAULT 1) RETURNS void
LANGUAGE plpgsql AS $$
DECLARE v_satir int;
BEGIN
  EXECUTE p_komut;
  GET DIAGNOSTICS v_satir = ROW_COUNT;
  IF v_satir <> p_satir THEN
    RAISE EXCEPTION USING ERRCODE = 'TF000',
      MESSAGE = format('%s BAŞARISIZ: %s satır bekleniyordu, %s satır etkilendi', p_test, p_satir, v_satir);
  END IF;
  RAISE NOTICE '% geçti', p_test;
END $$;

-- Durum denetimi: koşul doğru olmalıdır (NULL da başarısızdır).
CREATE FUNCTION pg_temp.dogru_olmali(p_test text, p_kosul boolean) RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
  IF p_kosul IS NOT TRUE THEN
    RAISE EXCEPTION USING ERRCODE = 'TF000', MESSAGE = p_test || ' BAŞARISIZ: beklenen durum oluşmadı';
  END IF;
  RAISE NOTICE '% geçti', p_test;
END $$;

-- Test verisi: üretilen veriden bağımsız, 9000 ve üzeri numaralar
INSERT INTO sube OVERRIDING SYSTEM VALUE VALUES (9001, 'Test Şubesi', 'Trabzon', '2025-01-01');
INSERT INTO salon VALUES (9001, 1, 'Test Salonu 1', 20), (9001, 2, 'Test Salonu 2', 20);
INSERT INTO kisi OVERRIDING SYSTEM VALUE VALUES
  (9001, 'Test', 'Üye Bir', 'test1@ornek.example', '1990-01-01'), (9002, 'Test', 'Üye İki', NULL, NULL),
  (9003, 'Test', 'Eğitmen Bir', NULL, NULL), (9004, 'Test', 'Eğitmen İki', NULL, NULL);
INSERT INTO uye VALUES (9001, '2026-01-01', NULL), (9002, '2026-01-01', NULL);
INSERT INTO egitmen VALUES (9003, '2025-01-01'), (9004, '2025-01-01');
INSERT INTO uyelik_paketi OVERRIDING SYSTEM VALUE VALUES (9001, 'Test Paketi', 'tum_subeler', 12, true);
INSERT INTO paket_ucreti VALUES (9001, '2026-01-01', '2026-06-30', 1000);
INSERT INTO uyelik OVERRIDING SYSTEM VALUE VALUES
  (9001, 9001, 9001, 9001, '2026-01-01', '2026-01-01', '2026-12-31'),
  (9002, 9002, 9001, 9001, '2026-01-01', '2026-01-01', '2026-12-31');
INSERT INTO brans OVERRIDING SYSTEM VALUE VALUES (9001, 'Test Branşı A', NULL), (9002, 'Test Branşı B', NULL);
INSERT INTO egitmen_brans VALUES (9003, 9001, '2025-02-01'), (9004, 9001, '2025-02-01'), (9004, 9002, '2025-02-01');
INSERT INTO grup_dersi OVERRIDING SYSTEM VALUE VALUES
  (9001, 9001, 'Test Dersi A', 'orta'), (9002, 9002, 'Test Dersi B', 'orta');
INSERT INTO ders_oturumu OVERRIDING SYSTEM VALUE VALUES
  (9001, 9001, 9001, 9003, 9001, 1, '2026-06-01 10:00', '2026-06-01 11:00', 5);
INSERT INTO rezervasyon (uye_id, oturum_id, talep_zamani) VALUES (9001, 9001, '2026-05-30 12:00');
-- Tek şubeli paket, ikinci şube, beş üye daha ve kontenjanı 1 olan oturumlar
INSERT INTO sube OVERRIDING SYSTEM VALUE VALUES (9002, 'Test Şubesi 2', 'Rize', '2025-01-01');
INSERT INTO uyelik_paketi OVERRIDING SYSTEM VALUE VALUES (9002, 'Test Tek Şube', 'tek_sube', 6, true);
INSERT INTO paket_ucreti VALUES (9002, '2026-01-01', NULL, 500);
INSERT INTO kisi OVERRIDING SYSTEM VALUE SELECT n, 'Test', 'Üye ' || n, NULL, NULL FROM generate_series(9011, 9015) AS n;
INSERT INTO uye SELECT n, '2026-01-01', NULL FROM generate_series(9011, 9015) AS n;
INSERT INTO uyelik (uye_id, paket_id, sube_id, satis_tarihi, baslangic_tarihi)
SELECT n, 9001, 9001, '2026-01-01', '2026-01-01' FROM generate_series(9011, 9014) AS n;
INSERT INTO uyelik (uyelik_id, uye_id, paket_id, sube_id, satis_tarihi, baslangic_tarihi) OVERRIDING SYSTEM VALUE
VALUES (9015, 9015, 9002, 9001, '2026-01-01', '2026-01-01');                -- 30 Haziran'da biter
INSERT INTO ders_oturumu OVERRIDING SYSTEM VALUE
SELECT 9100 + n, 9001, 9001, 9003, 9001, 1, timestamptz '2026-05-10 10:00' + n * interval '1 day',
       timestamptz '2026-05-10 11:00' + n * interval '1 day', 1 FROM generate_series(1, 12) AS n;

DO $test$
DECLARE
  oturum constant text := 'INSERT INTO ders_oturumu (ders_id, brans_id, egitmen_id, sube_id, salon_no, baslangic, bitis, kontenjan) VALUES ';
BEGIN
  -- İK-01 Geçerli ve şubeyi kapsayan üyelik olmadan turnike ve rezervasyon yok (son gün dahildir)
  PERFORM pg_temp.kabul_edilmeli('T-01a', $$INSERT INTO turnike_girisi (uye_id, sube_id, giris_zamani) VALUES (9015, 9001, '2026-06-30 23:59')$$);
  PERFORM pg_temp.reddedilmeli('T-01b', $$INSERT INTO turnike_girisi (uye_id, sube_id, giris_zamani) VALUES (9015, 9001, '2026-07-01 00:00')$$, 'IK001');
  PERFORM pg_temp.reddedilmeli('T-01c', $$INSERT INTO turnike_girisi (uye_id, sube_id, giris_zamani) VALUES (9015, 9002, '2026-06-01 10:00')$$, 'IK001');
  PERFORM pg_temp.kabul_edilmeli('T-01d', $$INSERT INTO turnike_girisi (uye_id, sube_id, giris_zamani) VALUES (9011, 9002, '2026-06-01 10:00')$$);
  PERFORM pg_temp.kabul_edilmeli('T-01e', $$INSERT INTO rezervasyon (uye_id, oturum_id, talep_zamani) VALUES (9015, 9001, '2026-05-30 12:00')$$);
  PERFORM pg_temp.kabul_edilmeli('T-01f', oturum || $$(9001, 9001, 9003, 9001, 1, '2026-07-01 10:00', '2026-07-01 11:00', 5)$$);
  PERFORM pg_temp.reddedilmeli('T-01g', $$INSERT INTO rezervasyon (uye_id, oturum_id, talep_zamani)
    SELECT 9015, oturum_id, '2026-06-29 12:00' FROM ders_oturumu WHERE egitmen_id = 9003 AND baslangic = '2026-07-01 10:00'$$, 'IK001');

  -- İK-02 Kontenjan 1: ilk istek kayıt, sonrakiler sırayla bekleme; iptalde ilk sıradaki kaydedilir
  INSERT INTO rezervasyon (uye_id, oturum_id, talep_zamani) VALUES (9011, 9112, '2026-05-15 10:00');
  INSERT INTO rezervasyon (uye_id, oturum_id, talep_zamani) VALUES (9012, 9112, '2026-05-15 11:00');
  INSERT INTO rezervasyon (uye_id, oturum_id, talep_zamani) VALUES (9013, 9112, '2026-05-15 12:00');
  PERFORM pg_temp.dogru_olmali('T-02a', (SELECT string_agg(durum || coalesce(sira_no, 0), ',' ORDER BY uye_id) = 'kayitli0,beklemede1,beklemede2'
                                         FROM rezervasyon WHERE oturum_id = 9112));
  PERFORM pg_temp.reddedilmeli('T-02b', $$UPDATE rezervasyon SET durum = 'kayitli', sira_no = NULL WHERE uye_id = 9012 AND oturum_id = 9112$$, 'IK002');

  -- İK-12 Bekleme sırası oturum içinde tekildir ve yalnız bekleyende zorunludur
  PERFORM pg_temp.kabul_edilmeli('T-12a', $$UPDATE rezervasyon SET sira_no = 3 WHERE uye_id = 9013 AND oturum_id = 9112$$);
  PERFORM pg_temp.reddedilmeli('T-12b', $$UPDATE rezervasyon SET sira_no = 1 WHERE uye_id = 9013 AND oturum_id = 9112$$,
                               '23505', 'uq_rezervasyon_bekleme');
  PERFORM pg_temp.reddedilmeli('T-12c', $$UPDATE rezervasyon SET sira_no = 2 WHERE uye_id = 9011 AND oturum_id = 9112$$,
                               '23514', 'ck_rezervasyon_sira');

  UPDATE rezervasyon SET durum = 'iptal', iptal_zamani = '2026-05-16 10:00' WHERE uye_id = 9011 AND oturum_id = 9112;
  PERFORM pg_temp.dogru_olmali('T-02c', (SELECT string_agg(durum || coalesce(sira_no, 0), ',' ORDER BY uye_id) = 'iptal0,kayitli0,beklemede3'
                                         FROM rezervasyon WHERE oturum_id = 9112));

  -- İK-03 Üç geç iptal: 11, 12 ve 13 Mayıs 09.00. İkincide engel yok, üçüncüden sonra 7 gün var.
  FOR i IN 1 .. 3 LOOP
    INSERT INTO rezervasyon (uye_id, oturum_id, talep_zamani) VALUES (9014, 9100 + i, '2026-05-10 12:00');
  END LOOP;
  UPDATE rezervasyon SET durum = 'iptal', iptal_zamani = '2026-05-11 09:00' WHERE uye_id = 9014 AND oturum_id = 9101;
  UPDATE rezervasyon SET durum = 'iptal', iptal_zamani = '2026-05-12 09:00' WHERE uye_id = 9014 AND oturum_id = 9102;
  PERFORM pg_temp.kabul_edilmeli('T-03a', $$INSERT INTO rezervasyon (uye_id, oturum_id, talep_zamani) VALUES (9014, 9104, '2026-05-12 12:00')$$);
  UPDATE rezervasyon SET durum = 'iptal', iptal_zamani = '2026-05-13 09:00' WHERE uye_id = 9014 AND oturum_id = 9103;
  PERFORM pg_temp.reddedilmeli('T-03b', $$INSERT INTO rezervasyon (uye_id, oturum_id, talep_zamani) VALUES (9014, 9111, '2026-05-20 08:59')$$, 'IK003');
  PERFORM pg_temp.kabul_edilmeli('T-03c', $$INSERT INTO rezervasyon (uye_id, oturum_id, talep_zamani) VALUES (9014, 9111, '2026-05-20 09:00')$$);

  -- İK-04 Eğitmen aynı saatte iki oturumda olamaz; yalnız yetkin olduğu branşta ders verir
  PERFORM pg_temp.kabul_edilmeli('T-04a', oturum || $$(9001, 9001, 9003, 9001, 2, '2026-06-01 11:00', '2026-06-01 12:00', 5)$$);
  PERFORM pg_temp.reddedilmeli('T-04b', oturum || $$(9001, 9001, 9003, 9001, 2, '2026-06-01 10:30', '2026-06-01 11:00', 5)$$,
                               '23P01', 'ex_ders_oturumu_egitmen');
  PERFORM pg_temp.kabul_edilmeli('T-04c', oturum || $$(9002, 9002, 9004, 9001, 2, '2026-06-02 10:00', '2026-06-02 11:00', 5)$$);
  PERFORM pg_temp.reddedilmeli('T-04d', oturum || $$(9002, 9002, 9003, 9001, 2, '2026-06-03 10:00', '2026-06-03 11:00', 5)$$,
                               '23503', 'fk_ders_oturumu_yetki');

  -- İK-05 Yılda en çok 30 gün dondurma; bitiş tarihi uzar; dondurulmuşken giriş yok
  PERFORM pg_temp.kabul_edilmeli('T-05a', $$INSERT INTO uyelik_dondurma VALUES (9015, 1, '2026-02-01', '2026-02-20')$$);
  PERFORM pg_temp.dogru_olmali('T-05b', (SELECT bitis_tarihi = '2026-07-20' FROM uyelik WHERE uyelik_id = 9015));
  PERFORM pg_temp.reddedilmeli('T-05c', $$INSERT INTO uyelik_dondurma VALUES (9015, 2, '2026-03-01', '2026-03-11')$$, 'IK005');
  PERFORM pg_temp.kabul_edilmeli('T-05d', $$INSERT INTO uyelik_dondurma VALUES (9015, 2, '2026-03-01', '2026-03-10')$$);
  PERFORM pg_temp.reddedilmeli('T-05e', $$INSERT INTO turnike_girisi (uye_id, sube_id, giris_zamani) VALUES (9015, 9001, '2026-03-10 10:00')$$, 'IK005');
  DELETE FROM uyelik_dondurma WHERE uyelik_id = 9015;
  PERFORM pg_temp.dogru_olmali('T-05f', (SELECT bitis_tarihi = '2026-06-30' FROM uyelik WHERE uyelik_id = 9015));

  -- İK-06 Ücret aralıkları çakışmaz
  PERFORM pg_temp.kabul_edilmeli('T-06a', $$INSERT INTO paket_ucreti VALUES (9001, '2026-07-01', NULL, 1200)$$);
  PERFORM pg_temp.reddedilmeli('T-06b', $$INSERT INTO paket_ucreti VALUES (9001, '2026-06-30', '2026-06-30', 1100)$$,
                               '23P01', 'ex_paket_ucreti_aralik');

  PERFORM pg_temp.dogru_olmali('T-06c', (SELECT ucret = 1000 FROM v_uyelik_satis WHERE uyelik_id = 9001));  -- zamdan önceki ücret
  PERFORM pg_temp.reddedilmeli('T-06d', $$INSERT INTO uyelik (uye_id, paket_id, sube_id, satis_tarihi, baslangic_tarihi)
                                          VALUES (9001, 9001, 9001, '2025-12-31', '2027-06-01')$$, 'IK006');

  -- İK-07 Denetim izi: üç işlem de eski ve yeni değerle yazılır; tutarsız kayıt kabul edilmez
  INSERT INTO paket_ucreti VALUES (9001, '2025-01-01', '2025-01-31', 700);
  UPDATE paket_ucreti SET ucret = 750 WHERE paket_id = 9001 AND baslangic_tarihi = '2025-01-01';
  DELETE FROM paket_ucreti WHERE paket_id = 9001 AND baslangic_tarihi = '2025-01-01';
  PERFORM pg_temp.dogru_olmali('T-07a', (
    SELECT string_agg(format('%s:%s>%s', islem, eski_deger ->> 'ucret', yeni_deger ->> 'ucret'), ' ' ORDER BY denetim_id)
           = 'INSERT:>700.00 UPDATE:700.00>750.00 DELETE:750.00>'
           AND bool_and(kullanici = session_user AND islem_zamani >= now())
    FROM denetim_izi WHERE tablo_adi = 'paket_ucreti'
     AND coalesce(yeni_deger, eski_deger) @> '{"paket_id": 9001, "baslangic_tarihi": "2025-01-01"}'));
  PERFORM pg_temp.dogru_olmali('T-07b', (SELECT count(DISTINCT tablo_adi) = 3 FROM denetim_izi
    WHERE islem_zamani >= now() AND tablo_adi IN ('uyelik', 'rezervasyon', 'paket_ucreti')));
  PERFORM pg_temp.reddedilmeli('T-07c', $$INSERT INTO denetim_izi (tablo_adi, islem, yeni_deger) VALUES ('uyelik', 'DELETE', '{}')$$,
                               '23514', 'ck_denetim_izi_deger');

  -- İK-08 Salon numarası şube içinde tekildir
  PERFORM pg_temp.kabul_edilmeli('T-08a', $$INSERT INTO salon VALUES (9001, 3, 'Test Salonu 3', 10)$$);
  PERFORM pg_temp.reddedilmeli('T-08b', $$INSERT INTO salon VALUES (9001, 1, 'Kopya', 10)$$, '23505', 'pk_salon');

  -- İK-09 Aynı salonda çakışan iki oturum olamaz
  PERFORM pg_temp.kabul_edilmeli('T-09a', oturum || $$(9001, 9001, 9004, 9001, 2, '2026-06-01 09:00', '2026-06-01 10:00', 5)$$);
  PERFORM pg_temp.reddedilmeli('T-09b', oturum || $$(9001, 9001, 9004, 9001, 1, '2026-06-01 10:30', '2026-06-01 11:30', 5)$$,
                               '23P01', 'ex_ders_oturumu_salon');

  -- İK-10 Oturum 30 dakika ile 3 saat arasındadır (sınır değerler dahil)
  PERFORM pg_temp.kabul_edilmeli('T-10a', oturum || $$(9001, 9001, 9003, 9001, 1, '2026-06-04 10:00', '2026-06-04 13:00', 5)$$);
  PERFORM pg_temp.reddedilmeli('T-10b', oturum || $$(9001, 9001, 9003, 9001, 1, '2026-06-05 10:00', '2026-06-05 10:29', 5)$$,
                               '23514', 'ck_ders_oturumu_sure');

  -- İK-11 Üye bir oturuma en çok bir kez kaydolur
  PERFORM pg_temp.kabul_edilmeli('T-11a', $$INSERT INTO rezervasyon (uye_id, oturum_id, talep_zamani) VALUES (9002, 9001, '2026-05-30 13:00')$$);
  PERFORM pg_temp.reddedilmeli('T-11b', $$INSERT INTO rezervasyon (uye_id, oturum_id, talep_zamani) VALUES (9001, 9001, '2026-05-30 14:00')$$,
                               '23505', 'pk_rezervasyon');
  PERFORM pg_temp.reddedilmeli('T-11c', $$UPDATE rezervasyon SET durum = 'kayitli', iptal_zamani = NULL WHERE uye_id = 9011 AND oturum_id = 9112$$, 'IK011');

  -- İK-13 Üye kendini tavsiye edemez ve zincirde döngü olamaz
  PERFORM pg_temp.kabul_edilmeli('T-13a', 'UPDATE uye SET tavsiye_eden_uye_id = 9001 WHERE uye_id = 9002');
  PERFORM pg_temp.reddedilmeli('T-13b', 'UPDATE uye SET tavsiye_eden_uye_id = 9001 WHERE uye_id = 9001',
                               '23514', 'ck_uye_kendini_tavsiye');
  PERFORM pg_temp.kabul_edilmeli('T-13c', 'UPDATE uye SET tavsiye_eden_uye_id = 9002 WHERE uye_id = 9011');
  PERFORM pg_temp.reddedilmeli('T-13d', 'UPDATE uye SET tavsiye_eden_uye_id = 9011 WHERE uye_id = 9001', 'IK013');

  -- İK-14 E-posta büyük/küçük harf duyarsız tekildir; boş bırakılabilir
  PERFORM pg_temp.kabul_edilmeli('T-14a', $$UPDATE kisi SET eposta = 'test2@ornek.example' WHERE kisi_id = 9002$$);
  PERFORM pg_temp.reddedilmeli('T-14b', $$UPDATE kisi SET eposta = 'TEST1@ornek.example' WHERE kisi_id = 9003$$,
                               '23505', 'uq_kisi_eposta');

  -- İK-15 Üyenin üyelik dönemleri çakışmaz
  PERFORM pg_temp.kabul_edilmeli('T-15a', $$INSERT INTO uyelik (uye_id, paket_id, sube_id, satis_tarihi, baslangic_tarihi, bitis_tarihi)
                                            VALUES (9001, 9001, 9001, '2026-12-20', '2027-01-01', '2027-12-31')$$);
  PERFORM pg_temp.reddedilmeli('T-15b', $$INSERT INTO uyelik (uye_id, paket_id, sube_id, satis_tarihi, baslangic_tarihi, bitis_tarihi)
                                            VALUES (9002, 9001, 9001, '2026-12-20', '2026-12-31', '2027-12-30')$$,
                               '23P01', 'ex_uyelik_aralik');

  -- İK-16 Bir üyeliğin dondurma aralıkları çakışmaz
  PERFORM pg_temp.kabul_edilmeli('T-16a', $$INSERT INTO uyelik_dondurma VALUES (9002, 1, '2026-03-01', '2026-03-10')$$);
  PERFORM pg_temp.reddedilmeli('T-16b', $$INSERT INTO uyelik_dondurma VALUES (9002, 2, '2026-03-10', '2026-03-12')$$,
                               '23P01', 'ex_uyelik_dondurma_aralik');
  PERFORM pg_temp.reddedilmeli('T-16c', $$INSERT INTO uyelik_dondurma VALUES (9002, 2, '2027-01-08', '2027-01-12')$$, 'IK016');

  -- İK-17 Her kişi üye ya da eğitmendir (denetim normalde COMMIT anında yapılır)
  SET CONSTRAINTS ALL IMMEDIATE;
  SET CONSTRAINTS ALL DEFERRED;
  PERFORM pg_temp.kabul_edilmeli('T-17a', $$WITH k AS (INSERT INTO kisi (ad, soyad) VALUES ('Test', 'Yeni') RETURNING kisi_id)
                                            INSERT INTO egitmen SELECT kisi_id, '2026-01-01' FROM k$$);
  SET CONSTRAINTS ALL IMMEDIATE;
  PERFORM pg_temp.reddedilmeli('T-17b', $$INSERT INTO kisi (ad, soyad) VALUES ('Test', 'Tipsiz')$$, 'IK017');
  PERFORM pg_temp.reddedilmeli('T-17c', 'DELETE FROM egitmen WHERE egitmen_id = (SELECT max(egitmen_id) FROM egitmen)', 'IK017');
  SET CONSTRAINTS ALL DEFERRED;

  -- İK-18 İptal zamanı yalnız iptalde doludur ve talepten önce olamaz
  PERFORM pg_temp.kabul_edilmeli('T-18a', $$UPDATE rezervasyon SET durum = 'iptal', iptal_zamani = '2026-05-31 09:00' WHERE uye_id = 9002 AND oturum_id = 9001$$);
  PERFORM pg_temp.reddedilmeli('T-18b', $$UPDATE rezervasyon SET iptal_zamani = '2026-05-29 09:00' WHERE uye_id = 9002 AND oturum_id = 9001$$,
                               '23514', 'ck_rezervasyon_iptal');
  PERFORM pg_temp.reddedilmeli('T-18c', $$INSERT INTO rezervasyon (uye_id, oturum_id, talep_zamani) VALUES (9012, 9001, '2026-06-01 10:00')$$, 'IK018');
  PERFORM pg_temp.reddedilmeli('T-18d', $$UPDATE rezervasyon SET durum = 'iptal', iptal_zamani = '2026-06-01 10:00' WHERE uye_id = 9001 AND oturum_id = 9001$$, 'IK018');

  -- Görünüm: WITH CHECK OPTION
  PERFORM pg_temp.kabul_edilmeli('T-V1a', $$INSERT INTO v_satistaki_paket (ad, kapsam, sure_ay, aktif) VALUES ('Test Yaz', 'tek_sube', 2, true)$$);
  PERFORM pg_temp.reddedilmeli('T-V1b', $$INSERT INTO v_satistaki_paket (ad, kapsam, sure_ay, aktif) VALUES ('Test Kış', 'tek_sube', 2, false)$$, '44000');

  -- Çok adımlı işlem: uye_kaydet üç tabloya yazar. Paketin 2024'te ücreti olmadığından üçüncü adım
  -- hata verir; ilk iki adımın (kişi ve üye) izi kalmamalıdır.
  PERFORM pg_temp.reddedilmeli('T-İ1a', $$SELECT uye_kaydet('Test', 'Yarım', 'yarim@ornek.example', 9001, 9001, '2024-01-01')$$, 'IK006');
  PERFORM pg_temp.dogru_olmali('T-İ1b', NOT EXISTS (SELECT FROM kisi WHERE eposta = 'yarim@ornek.example')
                                        AND NOT EXISTS (SELECT FROM uye WHERE kayit_tarihi = '2024-01-01'));
  PERFORM pg_temp.kabul_edilmeli('T-İ1c', $$SELECT uye_kaydet('Test', 'Tam', 'tam@ornek.example', 9001, 9001, '2026-08-01')$$);
  PERFORM pg_temp.dogru_olmali('T-İ1d', EXISTS (SELECT FROM kisi AS k JOIN uyelik AS u ON u.uye_id = k.kisi_id
                                                WHERE k.eposta = 'tam@ornek.example' AND u.bitis_tarihi = '2027-07-31'));
  -- ucret_degistir: ikinci adım CHECK'e takılınca kapatılan aralık yeniden açık kalır
  PERFORM pg_temp.reddedilmeli('T-İ2a', $$CALL ucret_degistir(9001, '2027-03-01', -5)$$, '23514', 'ck_paket_ucreti_tutar');
  PERFORM pg_temp.dogru_olmali('T-İ2b', (SELECT bitis_tarihi IS NULL FROM paket_ucreti WHERE paket_id = 9001 AND baslangic_tarihi = '2026-07-01'));

  RAISE NOTICE 'Tüm kural testleri geçti';
END $test$;

ROLLBACK;
