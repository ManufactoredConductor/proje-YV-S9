-- R6 İş sorusu: Her çeyrekte katılım ve gelmeme oranı bir önceki çeyreğe göre nasıl değişti?
-- Teknik: Dönem karşılaştırma (LAG)
SELECT yil || '-Ç' || ceyrek AS donem, katilim, katilim - lag(katilim) OVER w AS fark,
       round(100.0 * (katilim - lag(katilim) OVER w) / lag(katilim) OVER w, 1) AS degisim_yuzdesi,
       gelmeme_yuzdesi, gelmeme_yuzdesi - lag(gelmeme_yuzdesi) OVER w AS gelmeme_farki
FROM (SELECT t.yil, t.ceyrek, sum(f.katildi) AS katilim,
             round(100.0 * sum(f.gelmedi) / sum(f.katildi + f.gelmedi), 1) AS gelmeme_yuzdesi
      FROM analitik.olgu_rezervasyon AS f JOIN analitik.boyut_tarih AS t USING (tarih)
      WHERE t.yil = 2026 GROUP BY t.yil, t.ceyrek) AS x
WINDOW w AS (ORDER BY yil, ceyrek)
ORDER BY yil, ceyrek;
