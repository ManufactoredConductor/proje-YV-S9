-- V4: görünümler ve somutlaştırılmış görünüm

-- Güncellenebilir görünüm: satış ekranı yalnız satıştaki paketleri görür, ekler ve düzeltir.
-- WITH CHECK OPTION, görünümden görünmeyecek (aktif = false) satır yazılmasını reddeder.
CREATE VIEW v_satistaki_paket AS
SELECT paket_id, ad, kapsam, sure_ay, aktif FROM uyelik_paketi WHERE aktif
WITH CASCADED CHECK OPTION;

-- İK-03: ceza sayılan olaylar. Kayıtlıyken oturuma 2 saatten az kala iptal ya da gelmeme.
-- İptal satırında sira_no doluysa üye bekleme listesinden çıkmıştır, ceza değildir (KG-02).
CREATE VIEW v_ceza AS
SELECT r.uye_id, r.oturum_id,
       CASE r.durum WHEN 'gelmedi' THEN 'gelmeme' ELSE 'gec_iptal' END AS neden,
       CASE r.durum WHEN 'gelmedi' THEN o.baslangic ELSE r.iptal_zamani END AS ceza_zamani
FROM rezervasyon AS r JOIN ders_oturumu AS o USING (oturum_id)
WHERE r.durum = 'gelmedi'
   OR r.durum = 'iptal' AND r.sira_no IS NULL AND r.iptal_zamani > o.baslangic - interval '2 hours';

-- İK-06: her üyelik, satış tarihinde geçerli olan ücretle
CREATE VIEW v_uyelik_satis AS
SELECT u.uyelik_id, u.uye_id, u.paket_id, u.sube_id, u.satis_tarihi, f.ucret
FROM uyelik AS u
JOIN paket_ucreti AS f ON f.paket_id = u.paket_id
 AND u.satis_tarihi >= f.baslangic_tarihi AND (f.bitis_tarihi IS NULL OR u.satis_tarihi <= f.bitis_tarihi);

-- Şubelerin aylık doluluğu (yoklaması alınmış oturumlar).
-- Yenileme: her gece bir kez REFRESH MATERIALIZED VIEW CONCURRENTLY mv_sube_aylik_doluluk;
-- CONCURRENTLY okuyanları bekletmez, bunun için benzersiz indeks gerekir.
CREATE MATERIALIZED VIEW mv_sube_aylik_doluluk AS
SELECT o.sube_id, date_trunc('month', o.baslangic AT TIME ZONE 'Europe/Istanbul')::date AS ay,
       count(*) AS oturum_sayisi, sum(o.kontenjan) AS toplam_kontenjan, sum(k.katilan) AS katilan,
       round(100.0 * sum(k.katilan) / sum(o.kontenjan), 1) AS doluluk_yuzdesi
FROM ders_oturumu AS o
CROSS JOIN LATERAL (SELECT count(*) FILTER (WHERE r.durum = 'katildi') AS katilan,
                           count(*) FILTER (WHERE r.durum IN ('katildi', 'gelmedi')) AS yoklama
                    FROM rezervasyon AS r WHERE r.oturum_id = o.oturum_id) AS k
WHERE k.yoklama > 0
GROUP BY 1, 2;
CREATE UNIQUE INDEX uq_mv_sube_aylik_doluluk ON mv_sube_aylik_doluluk (sube_id, ay);
