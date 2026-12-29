-- R5 İş sorusu: Kayıt ayına göre üyelerin yüzde kaçı sonraki aylarda derse katılmayı sürdürüyor?
-- Teknik: Kohort (tutma) analizi
-- a0 kayıt ayıdır. Henüz tamamlanmamış aylar NULL'dır, 0 değildir.
WITH kohort AS (
  SELECT kayit_ayi, count(*) AS uye FROM analitik.boyut_uye
  WHERE kayit_ayi BETWEEN '2026-01-01' AND '2026-12-01' GROUP BY kayit_ayi
), etkin AS (
  SELECT u.kayit_ayi,
         (extract(year FROM t.ay) - extract(year FROM u.kayit_ayi)) * 12
         + extract(month FROM t.ay) - extract(month FROM u.kayit_ayi) AS n, count(DISTINCT f.uye_id) AS uye
  FROM analitik.olgu_rezervasyon AS f
  JOIN analitik.boyut_uye AS u USING (uye_id) JOIN analitik.boyut_tarih AS t USING (tarih)
  WHERE f.katildi = 1 GROUP BY 1, 2
), oran AS (
  SELECT k.kayit_ayi, k.uye, g.n, CASE WHEN k.kayit_ayi + make_interval(months => g.n) <= date '2026-12-01'
         THEN round(100.0 * coalesce(e.uye, 0) / k.uye) END AS yuzde
  FROM kohort AS k CROSS JOIN generate_series(0, 6) AS g(n) LEFT JOIN etkin AS e ON e.kayit_ayi = k.kayit_ayi AND e.n = g.n
)
SELECT to_char(kayit_ayi, 'YYYY-MM') AS kayit_ayi, uye,
       max(yuzde) FILTER (WHERE n = 0) AS a0, max(yuzde) FILTER (WHERE n = 1) AS a1, max(yuzde) FILTER (WHERE n = 2) AS a2,
       max(yuzde) FILTER (WHERE n = 3) AS a3, max(yuzde) FILTER (WHERE n = 4) AS a4, max(yuzde) FILTER (WHERE n = 5) AS a5,
       max(yuzde) FILTER (WHERE n = 6) AS a6
FROM oran GROUP BY oran.kayit_ayi, uye
ORDER BY kayit_ayi;
