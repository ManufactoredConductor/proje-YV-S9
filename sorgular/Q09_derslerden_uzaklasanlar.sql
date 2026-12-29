-- Q09 İş sorusu: Ekim 2026'da derse katılıp Kasım 2026'da hiçbir derse katılmayan üyeler kimler?
-- ER yolu: KİŞİ (ÜYE) – rezervasyon yapar – DERS OTURUMU
-- Kapsama: Küme işlemi (EXCEPT)
WITH uzaklasan AS (
  SELECT r.uye_id FROM rezervasyon AS r JOIN ders_oturumu AS o USING (oturum_id)
  WHERE r.durum = 'katildi'
    AND o.baslangic >= timestamptz '2026-10-01 00:00+03' AND o.baslangic < timestamptz '2026-11-01 00:00+03'
  EXCEPT
  SELECT r.uye_id FROM rezervasyon AS r JOIN ders_oturumu AS o USING (oturum_id)
  WHERE r.durum = 'katildi'
    AND o.baslangic >= timestamptz '2026-11-01 00:00+03' AND o.baslangic < timestamptz '2026-12-01 00:00+03'
)
SELECT k.kisi_id AS uye_id, k.ad || ' ' || k.soyad AS uye, k.eposta
FROM uzaklasan AS z JOIN kisi AS k ON k.kisi_id = z.uye_id
ORDER BY k.kisi_id;
