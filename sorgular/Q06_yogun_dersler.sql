-- Q06 İş sorusu: Hangi derslerde oturumların en az yüzde 40'ında bekleme listesi oluştu?
-- ER yolu: GRUP DERSİ – dersindendir – DERS OTURUMU – rezervasyon yapar – ÜYE
-- Kapsama: GROUP BY + HAVING (1/2)
SELECT d.ad AS ders, count(*) AS oturum,
       count(*) FILTER (WHERE x.bekleyen > 0) AS listeli_oturum,
       round(100.0 * count(*) FILTER (WHERE x.bekleyen > 0) / count(*), 1) AS yuzde
FROM (SELECT o.oturum_id, o.ders_id, count(*) FILTER (WHERE r.sira_no IS NOT NULL) AS bekleyen
      FROM ders_oturumu AS o JOIN rezervasyon AS r USING (oturum_id)
      GROUP BY o.oturum_id) AS x
JOIN grup_dersi AS d USING (ders_id)
GROUP BY d.ders_id
HAVING count(*) FILTER (WHERE x.bekleyen > 0) >= 0.4 * count(*)
ORDER BY yuzde DESC, d.ders_id;
