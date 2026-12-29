# M5 · Analitik ve raporlama

## M5.1 Amaç

İşlemsel şema bir rezervasyonu doğru ve çakışmasız kaydetmek için tasarlandı. Yönetimin soruları ise tek kayıtla değil, binlerce rezervasyonun tarih, ders, şube ve üye özelliklerine göre özetiyle ilgilidir: hangi şube dolu, hangi derse talep artıyor, yeni üyeler kalıyor mu? Modül bu sorular için ayrı bir yıldız şema kurar, onu işlemsel şemadan besler ve 8 rapor üretir. Bütün nesneler `V6__m5_yildiz_sema.sql` içinde, `analitik` şemasındadır.

## M5.2 Yıldız şema

![Yıldız şema: ortada olgu, çevresinde dört boyut](yildiz_sema.svg)

**Olgunun tanesi:** bir üyenin bir oturuma yaptığı bir rezervasyon. Tane bu kadar ince seçildi, çünkü kohort raporu üyeyi, bekleme ve ceza soruları tek rezervasyonu gerektirir. Günlük özet daha küçük olurdu ama üye düzeyine inilemezdi.

| Sütun grubu | Sütunlar | Toplanabilirlik |
|---|---|---|
| Durum ölçüleri (0 ya da 1) | katildi, gelmedi, iptal, bekledi | Her boyutta toplanır |
| Süre ölçüsü | once_saat | Toplanmaz; ortalama ya da yüzdelik alınır |
| Oturum özelliği | kontenjan | Aynı oturumun her satırında yinelenir; toplanmadan önce oturum başına bire indirilir |
| Dejenere boyut | oturum_id | Kendi boyut tablosu yoktur; oturumları saymak için olguda durur |

Dört ölçünün hepsi 0 ise rezervasyon gelecekteki bir oturuma aittir ve henüz sonuçlanmamıştır.

Kontenjan bu şemanın en kolay yanlış kullanılacak sütunudur. 8 kişilik bir oturumda 10 rezervasyon varsa doğrudan `sum(kontenjan)` 80 verir. Panel görünümü bu yüzden önce oturuma göre gruplar.

## M5.3 İşlemsel ve analitik şema

| | İşlemsel şema | Yıldız şema |
|---|---|---|
| Amaç | Tek kaydı doğru yazmak | Çok kaydı hızlı özetlemek |
| Normal form | BCNF (bir bilinçli istisna) | Boyutlar 2NF |
| Yazan | Uygulama, tetikleyici denetimiyle | Yalnız yükleme fonksiyonu |
| Branş adına ulaşmak | Rezervasyon → oturum → ders → branş | Olgu → boyut_ders |
| Güncellik | Anlık | Son yüklemeye kadar |

**Denormalizasyon burada neden kabul edilir?** `boyut_ders` içinde branş adı her derste yinelenir. İşlemsel şemada bu bir güncelleme anomalisi doğururdu: branşın adı bir satırda değişip diğerinde eski kalabilirdi. Boyut tablosuna ise yalnız yükleme fonksiyonu yazar ve değeri her zaman tek doğru kaynaktan, `brans` tablosundan yeniden alır. Bozulan bir değer sonraki yüklemede düzelir. Karşılığında raporlar bir birleştirme eksik yapar ve sorguyu yazan kişi iki boyutlu bir modeli kolayca okur.

**Geçmişin korunması.** Boyutlarda değişen değer eskisinin üzerine yazılır (tip 1). Bir dersin adı değişirse eski raporlar da yeni adla görünür. Ücret gibi geçmişi önemli bir değer olguya girseydi geçerlilik aralığı tutan tip 2 boyut gerekirdi; ücret geçmişi işlemsel şemada V2 kuralıyla zaten saklanır.

## M5.4 Yükleme

**İlk yükleme** `INSERT … SELECT` ile yapılır. Tarih boyutu generate_series ile 2025–2028 için doldurulur. Dönüşüm `v_kaynak_rezervasyon`, `v_kaynak_uye` ve `v_kaynak_ders` görünümlerinde bir kez yazılmıştır; iki yükleme de aynı görünümleri kullanır.

**Artımlı yükleme** `analitik.artimli_yukle()` fonksiyonudur. Önce boyutlar, sonra olgu MERGE ile işlenir. Sıra önemlidir: yeni üyenin rezervasyonu, üye boyutta yokken yabancı anahtara takılırdı. Olgunun MERGE komutunda üç dal vardır:

```sql
WHEN MATCHED AND (h.…) IS DISTINCT FROM (k.…) THEN UPDATE …   -- durumu değişen
WHEN NOT MATCHED BY TARGET THEN INSERT …                      -- yeni rezervasyon
WHEN NOT MATCHED BY SOURCE THEN DELETE                        -- kaynakta silinen
```

İlk daldaki koşul, değişmeyen satırlara dokunulmasını önler. `=` yerine `IS DISTINCT FROM` kullanılır, çünkü NULL ile karşılaştırma `=` ile bilinmeyen sonuç verir ve değişiklik kaçar.

`artimli_yukleme_testi.sql` dört şeyi sınar:

| Test | Sınanan | Sonuç |
|---|---|---|
| M-1 | Kaynak değişmemişken yükleme 0 satır yazar | Geçti |
| M-2 | Bir ekleme, bir güncelleme ve bir silme tam 3 satır yazar | Geçti |
| M-3 | İkinci çalıştırma satır çoğaltmaz | Geçti |
| M-4 | Olgu tablosu kaynakla iki yönlü EXCEPT karşılaştırmasında aynıdır | Geçti |

**Sınırı:** Yazma artımlıdır ama okuma değildir; MERGE her seferinde bütün rezervasyonları karşılaştırır. Yaklaşık 15.700 satırda gecelik işin tamamı bir saniyeden kısa sürdü. Milyonlarca satırda kaynağı son değişikliklerle sınırlamak gerekir. `denetim_izi` tablosu rezervasyon değişikliklerini zamanıyla tuttuğu için bunun hazır kaynağıdır.

## M5.5 Panel ve yenileme

`mv_panel_aylik` her ay, şube ve branş için oturum, kontenjan, katılan, gelmeyen ve iptal sayılarını saklar. Yalnız yoklaması alınmış oturumları içerir; gelecekteki oturumlar doluluğu düşük göstermez.

| Karar | Seçilen | Gerekçe |
|---|---|---|
| Ne zaman | Her gece, `CALL analitik.panel_yenile()` | Panel bitmiş oturumlara bakar, gün içinde değişmesi gerekmez |
| Nasıl | Olgu artımlı, görünüm tam yenileme | PostgreSQL somutlaştırılmış görünümü yalnız baştan hesaplar; görünüm küçük olduğu için sorun değildir |
| Okuyanlar | REFRESH … CONCURRENTLY | Yenileme sırasında panel okunabilir; bunun için uq_mv_panel_aylik benzersiz indeksi vardır |
| Zamanlayıcı | Windows Görev Zamanlayıcı ya da cron | PostgreSQL'in kendi zamanlayıcısı yoktur; iş `psql -c "CALL analitik.panel_yenile()"` komutudur |

Zamanlayıcı bu projede kurulmadı, yordam elle çalıştırılarak denendi.

## M5.6 Raporlar

Raporların SQL dosyaları `modul/R1` – `R8`, sonuçları `modul/rapor_sonuclari.md` içindedir.

## M5.7 Sonuçların okunması

- **Doluluk** 2026 boyunca %68 ile %71 arasında kaldı (R8). Belirgin bir mevsim etkisi yoktur.
- **Hafta içi ile cumartesi** arasında anlamlı fark yoktur; günler 1.603 ile 1.669 katılım arasındadır (R2).
- **Kohort:** kayıt ayındaki oran (a0) sonraki aydan düşüktür (R5). Bunun nedeni ayın sonuna doğru kaydolanların o ay derse zamanının kalmamasıdır; düşük a0 üye kaybı değildir.
- **Rezervasyon** genellikle 3–4 gün önceden yapılır (R4). Yarısı daha geç geldiği için bekleme listesi son günlere kadar hareketlidir.

Veri sentetik olduğu için bu bulgular gerçek bir işletmeyi anlatmaz. Günlerin ve branşların birbirine yakın çıkması üretim betiğinin rastgele dağılımından gelir. Raporların doğruluğu iki yoldan denetlendi: M-4 olgunun kaynakla aynı olduğunu gösterir; R8'in aylık katılımı da işlemsel şemadan hesaplanan Q13 ile aynıdır.
