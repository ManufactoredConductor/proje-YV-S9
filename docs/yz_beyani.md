# Yapay zekâ kullanım beyanı

## Araç
Claude (Anthropic), model: Claude Opus 5.6. Claude uygulamasındaki proje sohbeti ve bu sohbete bağlı bulut çalışma ortamı üzerinden, 28–29 Aralık 2026'da kullanıldı.

## Ne için kullanıldı

Kullanım kapsamlıdır: depodaki dosyaların ilk hâlini yapay zekâ üretti.

| İş | Yapay zekânın payı | Benim payım |
|---|---|---|
| Senaryo ve modül seçimi | S9 ve M5'i önerdi | Seçimi yaptım |
| Varyasyon kuralları | V2 ve V4'ü önerdi | Geçici olarak seçtim (KG-01) |
| Tasarım çerçevesi | Varlıklar, anahtarlar ve kısıt yöntemlerini içeren istemi hazırladı | İnceleyip iş tanımı olarak verdim |
| SQL (V1–V6), testler, sorgular, raporlar | Yazdı ve çalıştırdı | Kendi bilgisayarımda kurup sınadım |
| Veri üretimi | Betiği yazdı; veri sentetiktir | – |
| ER diyagramı | Graphviz kaynağını yazdı | – |
| Belgeler, karar günlüğü metinleri, rapor | Metinleri yazdı | – |
| Git işlemleri | Yapmadı | Commit, etiket ve push işlemlerini yaptım |

## Örnek istem

Çalışmayı başlatan istemden kısaltmadan alınan bölümler:

> - Koşullu benzersizlik: (oturum_id, sira_no) WHERE durum = 'beklemede'.
> - Kontenjan tetikleyicisi oturum satırını FOR UPDATE ile kilitlesin.
> - Tetikleyici hataları İK numarasına göre özel ERRCODE versin (IK0xx). Olumsuz testler tam o kodu beklesin, başarısızlık kodu TF000 olsun, WHEN OTHERS kullanma.

## Çıktı nasıl doğrulandı

| Denetim | Nerede | Sonuç |
|---|---|---|
| Boş veri tabanına kurulum | PostgreSQL 19.0; bulutta (Linux) V1–V6, bilgisayarımda (Windows) V1–V5 | Hatasız |
| Her iş kuralı için olumlu ve olumsuz test | tests/kural_testleri.sql | 68 test geçti |
| Tetikleyicilerden önce yüklenen verinin kurallara uygunluğu | tests/veri_denetimi.sql | 12 denetimde 0 ihlal |
| Eşzamanlı 20 istek, kontenjanı 3 olan oturum | Bulut ortamında bir kez elle denendi | 3 kayıtlı, 17 bekleyen |
| Artımlı yükleme | modul/artimli_yukleme_testi.sql | 4 denetim geçti |
| Belgelerde adı geçen kısıt ve tetikleyiciler | Veri tabanı kataloğuyla karşılaştırıldı | Hepsi var |
| ER diyagramı | Yönergedeki sık hatalar listesi: FK niteliği yok, (min,max) yönü | Uygun |

Doğrulama sırasında yakalanıp düzeltilen yapay zekâ hataları:

- Veri üretiminde aynı `random()` ifadesi hem sıralamada hem hesapta kullanılınca rezervasyonların hepsi oturumdan önceki 14 saate yığılmıştı. Dağılım denetimiyle bulundu; sıralama `md5` ile ayrıldı.
- T-09b testinin verisi salon kuralının yanında eğitmen kuralını da çiğniyordu. Test, kısıt adını da denetlediği için durdu; veri düzeltildi.
- Q06'nın HAVING eşiği hiçbir dersi elemiyordu; eşik %40'a çıkarıldı.
