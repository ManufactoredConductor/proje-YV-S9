-- Q13 İş sorusu: 2026'da aylık ders katılımı bir önceki aya göre yüzde kaç değişti?
-- ER yolu: ÜYE – rezervasyon yapar – DERS OTURUMU
-- Kapsama: Pencere fonksiyonu: LAG (2/3)
SELECT to_char(ay, 'YYYY-MM') AS ay, katilim, lag(katilim) OVER w AS onceki_ay,
       round(100.0 * (katilim - lag(katilim) OVER w) / lag(katilim) OVER w, 1) AS degisim_yuzdesi
FROM (SELECT date_trunc('month', o.baslangic AT TIME ZONE 'Europe/Istanbul') AS ay, count(*) AS katilim
      FROM rezervasyon AS r JOIN ders_oturumu AS o USING (oturum_id)
      WHERE r.durum = 'katildi' GROUP BY 1) AS x
WINDOW w AS (ORDER BY ay)
ORDER BY ay;
