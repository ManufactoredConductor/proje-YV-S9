-- R8 İş sorusu: Aylık doluluk ne kadar, en dolu şube hangisi?
-- Teknik: Panel (somutlaştırılmış görünüm)
WITH sube_ay AS (
  SELECT ay, sube_id, sum(oturum) AS oturum, sum(kontenjan) AS kontenjan, sum(katilan) AS katilan
  FROM analitik.mv_panel_aylik GROUP BY ay, sube_id
)
SELECT to_char(a.ay, 'YYYY-MM') AS ay, sum(a.oturum) AS oturum, sum(a.kontenjan) AS kontenjan, sum(a.katilan) AS katilan,
       round(100.0 * sum(a.katilan) / sum(a.kontenjan), 1) AS doluluk_yuzdesi,
       (SELECT s.sube || ' (%' || round(100.0 * b.katilan / b.kontenjan) || ')'
        FROM sube_ay AS b JOIN analitik.boyut_sube AS s USING (sube_id)
        WHERE b.ay = a.ay ORDER BY 1.0 * b.katilan / b.kontenjan DESC, b.sube_id LIMIT 1) AS en_dolu_sube
FROM sube_ay AS a
GROUP BY a.ay
ORDER BY a.ay;
