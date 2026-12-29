-- R7 İş sorusu: Her şubede en çok katılım alan ilk 3 ders hangileri?
-- Teknik: Grup içi ilk N
-- rank(): eşit katılımda dersler aynı sırayı paylaşır
SELECT sube, sira, ders, katilim
FROM (SELECT s.sube_id, s.sube, d.ders, sum(f.katildi) AS katilim,
             rank() OVER (PARTITION BY s.sube_id ORDER BY sum(f.katildi) DESC) AS sira
      FROM analitik.olgu_rezervasyon AS f
      JOIN analitik.boyut_sube AS s USING (sube_id) JOIN analitik.boyut_ders AS d USING (ders_id)
      GROUP BY s.sube_id, d.ders_id) AS x
WHERE sira <= 3
ORDER BY sube_id, sira, ders;
