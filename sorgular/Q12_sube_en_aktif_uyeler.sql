-- Q12 İş sorusu: Her şubede 2026 boyunca en çok derse katılan ilk 3 üye kimdir?
-- ER yolu: KİŞİ (ÜYE) – rezervasyon yapar – DERS OTURUMU – salonda yapılır – SALON – şubede bulunur – ŞUBE
-- Kapsama: Pencere fonksiyonu: sıralama (1/3)
-- Pencere fonksiyonu WHERE içinde kullanılamaz; süzme dış sorguda yapılır.
SELECT s.ad AS sube, x.sira, k.ad || ' ' || k.soyad AS uye, x.katilim
FROM (SELECT o.sube_id, r.uye_id, count(*) AS katilim,
             row_number() OVER (PARTITION BY o.sube_id ORDER BY count(*) DESC, r.uye_id) AS sira
      FROM rezervasyon AS r JOIN ders_oturumu AS o USING (oturum_id)
      WHERE r.durum = 'katildi' AND o.baslangic < timestamptz '2027-01-01 00:00+03'
      GROUP BY o.sube_id, r.uye_id) AS x
JOIN sube AS s USING (sube_id)
JOIN kisi AS k ON k.kisi_id = x.uye_id
WHERE x.sira <= 3
ORDER BY x.sube_id, x.sira;
