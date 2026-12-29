-- Q10 İş sorusu: Pilates branşındaki derslerin hepsine en az bir kez katılmış üyeler kimler?
-- ER yolu: KİŞİ (ÜYE) – rezervasyon yapar – DERS OTURUMU – dersindendir – GRUP DERSİ – branşındadır – BRANŞ
-- Kapsama: Bölme (çift NOT EXISTS)
-- "Katılmadığı bir Pilates dersi bulunmayan üye"
SELECT k.kisi_id AS uye_id, k.ad || ' ' || k.soyad AS uye
FROM uye AS u JOIN kisi AS k ON k.kisi_id = u.uye_id
WHERE NOT EXISTS (
  SELECT FROM grup_dersi AS d JOIN brans AS b USING (brans_id)
  WHERE b.ad = 'Pilates'
    AND NOT EXISTS (SELECT FROM rezervasyon AS r JOIN ders_oturumu AS o USING (oturum_id)
                    WHERE r.uye_id = u.uye_id AND r.durum = 'katildi' AND o.ders_id = d.ders_id))
ORDER BY k.kisi_id;
