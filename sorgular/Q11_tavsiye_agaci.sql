-- Q11 İş sorusu: 1 numaralı üyenin doğrudan ve dolaylı olarak getirdiği üyeler kimler, kaçıncı düzeydeler?
-- ER yolu: ÜYE – tavsiye eder – ÜYE (öz-ilişki)
-- Kapsama: WITH RECURSIVE
WITH RECURSIVE agac AS (
  SELECT uye_id, 0 AS duzey, ARRAY[uye_id] AS yol FROM uye WHERE uye_id = 1
  UNION ALL
  SELECT u.uye_id, a.duzey + 1, a.yol || u.uye_id
  FROM uye AS u JOIN agac AS a ON u.tavsiye_eden_uye_id = a.uye_id
)
SELECT a.duzey, k.kisi_id AS uye_id, k.ad || ' ' || k.soyad AS uye, array_to_string(a.yol, ' > ') AS zincir
FROM agac AS a JOIN kisi AS k ON k.kisi_id = a.uye_id
WHERE a.duzey > 0
ORDER BY a.yol;
