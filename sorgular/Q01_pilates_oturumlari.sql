-- Q01 İş sorusu: Aralık 2026'da Pilates branşında hangi oturumlar, hangi şubede, hangi eğitmenle yapıldı?
-- ER yolu: BRANŞ – branşındadır – GRUP DERSİ – dersindendir – DERS OTURUMU – verir – EĞİTMEN (KİŞİ); DERS OTURUMU – salonda yapılır – SALON – şubede bulunur – ŞUBE
-- Kapsama: 4+ tablolu birleştirme (1/3)
SELECT o.oturum_id, to_char(o.baslangic AT TIME ZONE 'Europe/Istanbul', 'YYYY-MM-DD HH24:MI') AS baslangic,
       d.ad AS ders, s.ad AS sube, k.ad || ' ' || k.soyad AS egitmen
FROM brans AS b
JOIN grup_dersi AS d USING (brans_id)
JOIN ders_oturumu AS o USING (ders_id)
JOIN sube AS s USING (sube_id)
JOIN kisi AS k ON k.kisi_id = o.egitmen_id
WHERE b.ad = 'Pilates'
  AND o.baslangic >= timestamptz '2026-12-01 00:00+03' AND o.baslangic < timestamptz '2027-01-01 00:00+03'
ORDER BY o.baslangic, o.oturum_id;
