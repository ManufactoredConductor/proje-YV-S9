-- R1 İş sorusu: 2026'nın son çeyreğinde katılım il, şube ve ay kırılımında, ara toplamlarla nasıl dağıldı?
-- Teknik: ROLLUP (1/2)
SELECT CASE WHEN GROUPING(s.il) = 1 THEN 'Genel toplam' ELSE s.il END AS il,
       CASE WHEN GROUPING(s.sube) = 1 THEN '(tümü)' ELSE s.sube END AS sube,
       CASE WHEN GROUPING(t.ay) = 1 THEN '(tümü)' ELSE to_char(t.ay, 'YYYY-MM') END AS ay,
       sum(f.katildi) AS katilim, sum(f.gelmedi) AS gelmeme
FROM analitik.olgu_rezervasyon AS f
JOIN analitik.boyut_tarih AS t USING (tarih)
JOIN analitik.boyut_sube AS s USING (sube_id)
WHERE t.yil = 2026 AND t.ceyrek = 4
GROUP BY ROLLUP (s.il, s.sube, t.ay)
ORDER BY GROUPING(s.il) DESC, s.il, GROUPING(s.sube) DESC, s.sube, GROUPING(t.ay) DESC, t.ay;
