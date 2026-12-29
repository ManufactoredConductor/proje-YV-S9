-- Q05 İş sorusu: 28 Aralık 2026'da geçerli üyeliği olduğu hâlde hiç rezervasyon yapmamış üyeler kimler?
-- ER yolu: KİŞİ (ÜYE) – sahiptir – ÜYELİK; ÜYE – rezervasyon yapar – DERS OTURUMU (yok)
-- Kapsama: Anti-join, NOT EXISTS (2/2)
SELECT k.kisi_id AS uye_id, k.ad || ' ' || k.soyad AS uye, u.bitis_tarihi
FROM uyelik AS u
JOIN kisi AS k ON k.kisi_id = u.uye_id
WHERE date '2026-12-28' BETWEEN u.baslangic_tarihi AND u.bitis_tarihi
  AND NOT EXISTS (SELECT FROM rezervasyon AS r WHERE r.uye_id = u.uye_id)
ORDER BY k.kisi_id;
