-- Yüklenen verinin, tek satırlık kısıtlarla ifade edilemeyen kuralları sağladığını denetler.
-- Beklenen: her satırda ihlal = 0. İhlal varsa çalışma TF000 koduyla durur.
\set ON_ERROR_STOP on
\encoding UTF8
SET timezone = 'Europe/Istanbul';

CREATE TEMP TABLE denetim_sonucu AS
WITH gecerli AS (
  SELECT u.uyelik_id, u.uye_id, u.sube_id, p.kapsam, u.baslangic_tarihi AS bas, u.bitis_tarihi AS bit
  FROM uyelik AS u JOIN uyelik_paketi AS p USING (paket_id)
), rez AS (
  SELECT r.*, o.baslangic, o.sube_id, o.kontenjan FROM rezervasyon AS r JOIN ders_oturumu AS o USING (oturum_id)
), ceza AS MATERIALIZED (
  SELECT uye_id, CASE durum WHEN 'gelmedi' THEN baslangic ELSE iptal_zamani END AS zaman FROM rez
  WHERE durum = 'gelmedi' OR durum = 'iptal' AND sira_no IS NULL AND iptal_zamani > baslangic - interval '2 hours'
), engel AS MATERIALIZED (
  SELECT c.uye_id, c.zaman FROM ceza AS c
  WHERE (SELECT count(*) FROM ceza AS c2 WHERE c2.uye_id = c.uye_id
         AND c2.zaman > c.zaman - interval '30 days' AND c2.zaman <= c.zaman) >= 3
), zincir AS (
  WITH RECURSIVE z AS (
    SELECT uye_id FROM uye WHERE tavsiye_eden_uye_id IS NULL
    UNION ALL SELECT u.uye_id FROM uye AS u JOIN z ON u.tavsiye_eden_uye_id = z.uye_id)
  SELECT uye_id FROM z
)
SELECT 'İK-01 geçerli üyeliği olmayan rezervasyon' AS kural, count(*) AS ihlal FROM rez AS r
WHERE NOT EXISTS (SELECT FROM gecerli AS g WHERE g.uye_id = r.uye_id AND r.baslangic::date BETWEEN g.bas AND g.bit
                  AND (g.kapsam = 'tum_subeler' OR g.sube_id = r.sube_id))
   OR NOT EXISTS (SELECT FROM gecerli AS g WHERE g.uye_id = r.uye_id AND r.talep_zamani::date BETWEEN g.bas AND g.bit)
UNION ALL
SELECT 'İK-01 geçerli üyeliği olmayan turnike girişi', count(*) FROM turnike_girisi AS t
WHERE NOT EXISTS (SELECT FROM gecerli AS g WHERE g.uye_id = t.uye_id AND t.giris_zamani::date BETWEEN g.bas AND g.bit
                  AND (g.kapsam = 'tum_subeler' OR g.sube_id = t.sube_id))
UNION ALL
SELECT 'İK-02 kontenjan aşımı ya da boş yer varken bekleyen', count(*) FROM (
  SELECT FROM rez GROUP BY oturum_id, kontenjan
  HAVING count(*) FILTER (WHERE durum IN ('kayitli', 'katildi', 'gelmedi')) > kontenjan
      OR count(*) FILTER (WHERE durum = 'beklemede') > 0
         AND count(*) FILTER (WHERE durum IN ('kayitli', 'katildi', 'gelmedi')) < kontenjan) AS x
UNION ALL
SELECT 'İK-03 ceza engeli sürerken rezervasyon', count(*) FROM rez AS r
WHERE EXISTS (SELECT FROM engel AS e WHERE e.uye_id = r.uye_id
              AND r.talep_zamani > e.zaman AND r.talep_zamani < e.zaman + interval '7 days')
UNION ALL
SELECT 'İK-05 dondurulmuş üyelikle rezervasyon ya da giriş', count(*) FROM (
  SELECT uye_id, baslangic::date AS gun FROM rez UNION ALL SELECT uye_id, talep_zamani::date FROM rez
  UNION ALL SELECT uye_id, giris_zamani::date FROM turnike_girisi) AS h
JOIN uyelik AS u USING (uye_id) JOIN uyelik_dondurma AS d USING (uyelik_id)
WHERE h.gun BETWEEN d.baslangic_tarihi AND d.bitis_tarihi
UNION ALL
SELECT 'İK-05 yılda 30 günü aşan dondurma', count(*) FROM (
  SELECT FROM uyelik_dondurma AS d
  CROSS JOIN LATERAL generate_series(d.baslangic_tarihi, d.bitis_tarihi, interval '1 day') AS g
  GROUP BY d.uyelik_id, extract(year FROM g) HAVING count(*) > 30) AS x
UNION ALL
SELECT 'İK-05 bitiş tarihi = başlangıç + süre + dondurulan gün değil', count(*) FROM uyelik AS u
JOIN uyelik_paketi AS p USING (paket_id)
WHERE u.bitis_tarihi <> (u.baslangic_tarihi + make_interval(months => p.sure_ay))::date - 1
      + (SELECT coalesce(sum(d.bitis_tarihi - d.baslangic_tarihi + 1), 0)::int
         FROM uyelik_dondurma AS d WHERE d.uyelik_id = u.uyelik_id)
UNION ALL
SELECT 'İK-06 satış tarihinde ücreti olmayan üyelik', count(*) FROM uyelik AS u
WHERE NOT EXISTS (SELECT FROM paket_ucreti AS f WHERE f.paket_id = u.paket_id
                  AND u.satis_tarihi BETWEEN f.baslangic_tarihi AND coalesce(f.bitis_tarihi, 'infinity'))
UNION ALL
SELECT 'İK-13 tavsiye zincirinde döngü', count(*) FROM uye WHERE uye_id NOT IN (SELECT uye_id FROM zincir)
UNION ALL
SELECT 'İK-16 üyelik süresi dışında dondurma', count(*) FROM uyelik_dondurma AS d JOIN uyelik AS u USING (uyelik_id)
WHERE d.baslangic_tarihi < u.baslangic_tarihi OR d.bitis_tarihi > u.bitis_tarihi
UNION ALL
SELECT 'İK-17 ne üye ne eğitmen olan kişi', count(*) FROM kisi AS k
WHERE NOT EXISTS (SELECT FROM uye WHERE uye_id = k.kisi_id)
  AND NOT EXISTS (SELECT FROM egitmen WHERE egitmen_id = k.kisi_id)
UNION ALL
SELECT 'İK-18 oturum başladıktan sonra talep ya da iptal', count(*) FROM rez
WHERE talep_zamani >= baslangic OR iptal_zamani >= baslangic;

SELECT * FROM denetim_sonucu;

DO $$
BEGIN
  IF (SELECT sum(ihlal) FROM denetim_sonucu) > 0 THEN
    RAISE EXCEPTION USING ERRCODE = 'TF000', MESSAGE = 'Veri denetimi BAŞARISIZ';
  END IF;
  RAISE NOTICE 'Veri denetimi geçti';
END $$;
