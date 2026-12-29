-- Q15 İş sorusu: Yeni sezon kataloğu işlenince hangi paketler güncellenir, hangileri eklenir?
-- ER yolu: ÜYELİK PAKETİ
-- Kapsama: MERGE
-- Örnek veriyi değiştirmemek için transaction geri alınır.
BEGIN;
MERGE INTO uyelik_paketi AS p
USING (VALUES ('Standart Tek Şube 1 Ay', 'tek_sube', 1, true),
              ('Gündüz Tek Şube 12 Ay', 'tek_sube', 12, true),
              ('Aile Tüm Şubeler 12 Ay', 'tum_subeler', 12, true),
              ('Yaz Tek Şube 2 Ay', 'tek_sube', 2, true)) AS k(ad, kapsam, sure_ay, aktif)
ON p.ad = k.ad
WHEN MATCHED AND p.aktif <> k.aktif THEN UPDATE SET aktif = k.aktif
WHEN NOT MATCHED THEN INSERT (ad, kapsam, sure_ay, aktif) VALUES (k.ad, k.kapsam, k.sure_ay, k.aktif)
RETURNING merge_action() AS islem, p.ad AS paket, p.aktif;
ROLLBACK;
