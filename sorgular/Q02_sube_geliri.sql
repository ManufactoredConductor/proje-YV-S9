-- Q02 İş sorusu: 2026'da her şubenin üyelik geliri, satış günündeki ücretlerle ne kadardır?
-- ER yolu: ŞUBE – şubesine bağlıdır – ÜYELİK – pakettendir – ÜYELİK PAKETİ – ücretlenir – PAKET ÜCRETİ
-- Kapsama: 3 tablolu birleştirme (2/3), zamana bağlı birleştirme (İK-06)
SELECT s.sube_id, s.ad AS sube, count(*) AS satis, sum(f.ucret) AS gelir
FROM sube AS s
JOIN uyelik AS u USING (sube_id)
JOIN paket_ucreti AS f ON f.paket_id = u.paket_id AND u.satis_tarihi >= f.baslangic_tarihi
 AND (f.bitis_tarihi IS NULL OR u.satis_tarihi <= f.bitis_tarihi)
WHERE u.satis_tarihi BETWEEN '2026-01-01' AND '2026-12-31'
GROUP BY s.sube_id
ORDER BY gelir DESC, s.sube_id;
