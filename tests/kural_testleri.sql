-- Kural testleri. Çalıştırma: psql -h localhost -U postgres -d spor_salonu -f tests/kural_testleri.sql
-- Tek transaction içinde çalışır ve geri alınır. Olumsuz test beklenen hata koduyla (ve kısıt adıyla)
-- denetlenir; ihlal kabul edilirse TF000 koduyla durur.
-- Aşama 1: yalnız bildirimsel kısıtla sağlanan kurallar.
\set ON_ERROR_STOP on
\encoding UTF8
SET timezone = 'Europe/Istanbul';
BEGIN;

-- Olumsuz test yardımcısı: komut, beklenen SQLSTATE ve kısıt adıyla reddedilmelidir.
-- Başka bir hata olduğu gibi yukarı iletilir ve testi durdurur (WHEN OTHERS yoktur).
CREATE FUNCTION pg_temp.reddedilmeli(p_test text, p_komut text, p_kod text, p_kisit text) RETURNS void
LANGUAGE plpgsql AS $$
DECLARE v_kod text; v_kisit text;
BEGIN
  BEGIN
    EXECUTE p_komut;
    RAISE EXCEPTION USING ERRCODE = 'TF000', MESSAGE = p_test || ' BAŞARISIZ: kural ihlali kabul edildi';
  EXCEPTION
    WHEN unique_violation OR check_violation OR foreign_key_violation OR exclusion_violation THEN
      GET STACKED DIAGNOSTICS v_kod = RETURNED_SQLSTATE, v_kisit = CONSTRAINT_NAME;
  END;
  IF v_kod <> p_kod OR v_kisit <> p_kisit THEN
    RAISE EXCEPTION USING ERRCODE = 'TF000',
      MESSAGE = format('%s BAŞARISIZ: beklenen %s/%s, gelen %s/%s', p_test, p_kod, p_kisit, v_kod, v_kisit);
  END IF;
  RAISE NOTICE '% geçti: % (%)', p_test, p_kisit, p_kod;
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

DO $test$
DECLARE
  oturum constant text := 'INSERT INTO ders_oturumu (ders_id, brans_id, egitmen_id, sube_id, salon_no, baslangic, bitis, kontenjan) VALUES ';
BEGIN
  -- İK-04 Eğitmen aynı saatte iki oturumda olamaz; yalnız yetkin olduğu branşta ders verir
  PERFORM pg_temp.kabul_edilmeli('T-04a', oturum || $$(9001, 9001, 9003, 9001, 2, '2026-06-01 11:00', '2026-06-01 12:00', 5)$$);
  PERFORM pg_temp.reddedilmeli('T-04b', oturum || $$(9001, 9001, 9003, 9001, 2, '2026-06-01 10:30', '2026-06-01 11:00', 5)$$,
                               '23P01', 'ex_ders_oturumu_egitmen');
  PERFORM pg_temp.kabul_edilmeli('T-04c', oturum || $$(9002, 9002, 9004, 9001, 2, '2026-06-02 10:00', '2026-06-02 11:00', 5)$$);
  PERFORM pg_temp.reddedilmeli('T-04d', oturum || $$(9002, 9002, 9003, 9001, 2, '2026-06-03 10:00', '2026-06-03 11:00', 5)$$,
                               '23503', 'fk_ders_oturumu_yetki');

  -- İK-06 Ücret aralıkları çakışmaz
  PERFORM pg_temp.kabul_edilmeli('T-06a', $$INSERT INTO paket_ucreti VALUES (9001, '2026-07-01', NULL, 1200)$$);
  PERFORM pg_temp.reddedilmeli('T-06b', $$INSERT INTO paket_ucreti VALUES (9001, '2026-06-30', '2026-06-30', 1100)$$,
                               '23P01', 'ex_paket_ucreti_aralik');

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

  -- İK-12 Bekleme sırası oturum içinde tekildir ve yalnız bekleyende zorunludur
  PERFORM pg_temp.kabul_edilmeli('T-12a', $$UPDATE rezervasyon SET durum = 'beklemede', sira_no = 1 WHERE uye_id = 9001 AND oturum_id = 9001$$);
  PERFORM pg_temp.reddedilmeli('T-12b', $$UPDATE rezervasyon SET durum = 'beklemede', sira_no = 1 WHERE uye_id = 9002 AND oturum_id = 9001$$,
                               '23505', 'uq_rezervasyon_bekleme');
  PERFORM pg_temp.reddedilmeli('T-12c', $$UPDATE rezervasyon SET sira_no = 2 WHERE uye_id = 9002 AND oturum_id = 9001$$,
                               '23514', 'ck_rezervasyon_sira');

  -- İK-13 Üye kendini tavsiye edemez (döngü denetimi: Aşama 2)
  PERFORM pg_temp.kabul_edilmeli('T-13a', 'UPDATE uye SET tavsiye_eden_uye_id = 9001 WHERE uye_id = 9002');
  PERFORM pg_temp.reddedilmeli('T-13b', 'UPDATE uye SET tavsiye_eden_uye_id = 9001 WHERE uye_id = 9001',
                               '23514', 'ck_uye_kendini_tavsiye');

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

  -- İK-18 İptal zamanı yalnız iptalde doludur ve talepten önce olamaz
  PERFORM pg_temp.kabul_edilmeli('T-18a', $$UPDATE rezervasyon SET durum = 'iptal', iptal_zamani = '2026-05-31 09:00' WHERE uye_id = 9002 AND oturum_id = 9001$$);
  PERFORM pg_temp.reddedilmeli('T-18b', $$UPDATE rezervasyon SET iptal_zamani = '2026-05-29 09:00' WHERE uye_id = 9002 AND oturum_id = 9001$$,
                               '23514', 'ck_rezervasyon_iptal');

  RAISE NOTICE 'Tüm kural testleri geçti';
END $test$;

ROLLBACK;
