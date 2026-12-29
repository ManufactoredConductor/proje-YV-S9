-- Q08 İş sorusu: Aylık ücreti, aynı kapsamdaki paketlerin ortalamasından yüksek olan paketler hangileri (28 Aralık 2026)?
-- ER yolu: ÜYELİK PAKETİ – ücretlenir – PAKET ÜCRETİ
-- Kapsama: İlişkili alt sorgu
SELECT p.ad AS paket, p.kapsam, round(paket_ucreti_bul(p.paket_id, '2026-12-28') / p.sure_ay, 2) AS aylik_ucret
FROM uyelik_paketi AS p
WHERE paket_ucreti_bul(p.paket_id, '2026-12-28') / p.sure_ay >
      (SELECT avg(paket_ucreti_bul(p2.paket_id, '2026-12-28') / p2.sure_ay)
       FROM uyelik_paketi AS p2 WHERE p2.kapsam = p.kapsam)
ORDER BY p.kapsam, aylik_ucret DESC, p.paket_id;
