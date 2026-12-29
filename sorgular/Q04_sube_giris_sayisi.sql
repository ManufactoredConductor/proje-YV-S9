-- Q04 İş sorusu: Hiç girişi olmayanlar da dahil, her şubeye Aralık 2026'da kaç kez girildi?
-- ER yolu: ŞUBE – şubede olur – TURNİKE GİRİŞİ
-- Kapsama: Dış birleştirme (1/2)
-- Tarih koşulu ON içindedir; WHERE'e yazılsaydı girişi olmayan şubeler elenirdi.
SELECT s.sube_id, s.ad AS sube, count(t.giris_id) AS giris
FROM sube AS s
LEFT JOIN turnike_girisi AS t ON t.sube_id = s.sube_id
 AND t.giris_zamani >= timestamptz '2026-12-01 00:00+03' AND t.giris_zamani < timestamptz '2027-01-01 00:00+03'
GROUP BY s.sube_id
ORDER BY giris, s.sube_id;
