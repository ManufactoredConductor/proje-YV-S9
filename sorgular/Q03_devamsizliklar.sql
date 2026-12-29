-- Q03 İş sorusu: Kasım 2026'da kim, hangi şubedeki hangi derse kayıtlı olduğu hâlde gelmedi?
-- ER yolu: KİŞİ (ÜYE) – rezervasyon yapar – DERS OTURUMU – dersindendir – GRUP DERSİ; DERS OTURUMU – salonda yapılır – SALON – şubede bulunur – ŞUBE
-- Kapsama: 5 tablolu birleştirme (3/3)
SELECT o.baslangic::date AS gun, k.kisi_id AS uye_id, k.ad || ' ' || k.soyad AS uye, d.ad AS ders, s.ad AS sube
FROM rezervasyon AS r
JOIN kisi AS k ON k.kisi_id = r.uye_id
JOIN ders_oturumu AS o USING (oturum_id)
JOIN grup_dersi AS d USING (ders_id)
JOIN sube AS s USING (sube_id)
WHERE r.durum = 'gelmedi'
  AND o.baslangic >= timestamptz '2026-11-01 00:00+03' AND o.baslangic < timestamptz '2026-12-01 00:00+03'
ORDER BY o.baslangic, k.kisi_id;
