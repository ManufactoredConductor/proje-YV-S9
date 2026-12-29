-- R2 İş sorusu: Katılım branşa göre, haftanın gününe göre ve ikisi birlikte nasıl dağılıyor?
-- Teknik: GROUPING SETS (2/2)
SELECT CASE GROUPING(d.brans, t.haftanin_gunu) WHEN 3 THEN 'genel' WHEN 2 THEN 'gün' WHEN 1 THEN 'branş' ELSE 'branş ve gün' END AS duzey,
       coalesce(d.brans, '(tümü)') AS brans, coalesce(t.gun_adi, '(tümü)') AS gun, sum(f.katildi) AS katilim
FROM analitik.olgu_rezervasyon AS f
JOIN analitik.boyut_tarih AS t USING (tarih)
JOIN analitik.boyut_ders AS d USING (ders_id)
GROUP BY GROUPING SETS ((), (t.haftanin_gunu, t.gun_adi), (d.brans), (d.brans, t.haftanin_gunu, t.gun_adi))
ORDER BY GROUPING(d.brans, t.haftanin_gunu) DESC, t.haftanin_gunu, katilim DESC, brans;
