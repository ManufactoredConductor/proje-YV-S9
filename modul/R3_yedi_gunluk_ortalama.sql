-- R3 İş sorusu: Aralık 2026'da günlük katılımın son 7 günlük ortalaması nasıl seyretti?
-- Teknik: Hareketli ortalama
-- Ders olmayan pazar günleri de tarih boyutundan 0 olarak gelir. Pencere, süzmeden önce hesaplanır;
-- yoksa ayın ilk günlerinin ortalaması eksik günle çıkardı.
SELECT tarih, gun_adi, katilim, ortalama_7_gun
FROM (SELECT t.tarih, t.gun_adi, coalesce(sum(f.katildi), 0) AS katilim,
             round(avg(coalesce(sum(f.katildi), 0)) OVER (ORDER BY t.tarih ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 1) AS ortalama_7_gun
      FROM analitik.boyut_tarih AS t LEFT JOIN analitik.olgu_rezervasyon AS f USING (tarih)
      WHERE t.tarih BETWEEN '2026-11-01' AND '2026-12-27'
      GROUP BY t.tarih) AS x
WHERE tarih >= '2026-12-01'
ORDER BY tarih;
