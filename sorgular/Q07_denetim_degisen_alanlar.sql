-- Q07 İş sorusu: Denetim izine göre hangi tablonun hangi alanı en az iki kez değiştirildi?
-- ER yolu: Denetim izi (İK-07 teknik tablosu; ER modelinde ilişkisi yoktur)
-- Kapsama: JSON sorgusu, GROUP BY + HAVING (2/2)
SELECT d.tablo_adi, y.key AS alan, count(*) AS degisim,
       min(d.eski_deger ->> y.key) AS ornek_eski, min(y.value) AS ornek_yeni
FROM denetim_izi AS d
CROSS JOIN LATERAL jsonb_each_text(d.yeni_deger) AS y
WHERE d.islem = 'UPDATE' AND y.value IS DISTINCT FROM d.eski_deger ->> y.key
GROUP BY d.tablo_adi, y.key
HAVING count(*) >= 2
ORDER BY degisim DESC, d.tablo_adi, alan;
