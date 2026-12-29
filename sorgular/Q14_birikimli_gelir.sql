-- Q14 İş sorusu: 2026 üyelik geliri ay ay nasıl birikti?
-- ER yolu: ÜYELİK – pakettendir – ÜYELİK PAKETİ – ücretlenir – PAKET ÜCRETİ
-- Kapsama: Pencere fonksiyonu: birikimli toplam (3/3)
SELECT to_char(ay, 'YYYY-MM') AS ay, gelir,
       sum(gelir) OVER (ORDER BY ay ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS birikimli_gelir
FROM (SELECT date_trunc('month', satis_tarihi) AS ay, sum(ucret) AS gelir
      FROM v_uyelik_satis WHERE satis_tarihi BETWEEN '2026-01-01' AND '2026-12-31' GROUP BY 1) AS x
ORDER BY ay;
