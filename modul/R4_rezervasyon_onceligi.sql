-- R4 İş sorusu: Üyeler branşlara göre rezervasyonu kaç saat önce yapıyor (medyan ve %90)?
-- Teknik: Yüzdelik (percentile_cont)
SELECT d.brans, count(*) AS rezervasyon,
       round(percentile_cont(0.5) WITHIN GROUP (ORDER BY f.once_saat)::numeric, 1) AS medyan_saat,
       round(percentile_cont(0.9) WITHIN GROUP (ORDER BY f.once_saat)::numeric, 1) AS yuzde90_saat
FROM analitik.olgu_rezervasyon AS f JOIN analitik.boyut_ders AS d USING (ders_id)
GROUP BY d.brans
ORDER BY medyan_saat DESC, d.brans;
