# Kural izlenebilirlik tablosu

Testler: `tests/kural_testleri.sql`. "Aşama 2" yazan nesneler `V5__fonksiyon_tetikleyici.sql` ile gelecektir ve henüz sınanmamıştır.

| İK | Kural (kısa) | Mekanizma | Nesne | Testler |
|---|---|---|---|---|
| İK-01 | Paket kapsamı ve süresi; geçersiz üyelikle giriş ve rezervasyon yok | Tetikleyici | Aşama 2 | Aşama 2 |
| İK-02 | Kontenjan, bekleme listesi, otomatik kayıt | Tetikleyici | Aşama 2 | Aşama 2 |
| İK-03 | 30 günde 3 ceza, 7 gün engel | Tetikleyici | Aşama 2 | Aşama 2 |
| İK-04 | Eğitmen çakışması | EXCLUDE | ex_ders_oturumu_egitmen | T-04a, T-04b |
| İK-04 | Eğitmenin branş yetkisi | Bileşik FK | fk_ders_oturumu_yetki, fk_ders_oturumu_ders | T-04c, T-04d |
| İK-05 | Yılda 30 gün dondurma, bitişin uzaması | CHECK (tek kayıt) + tetikleyici | ck_uyelik_dondurma_aralik; tetikleyici Aşama 2 | Aşama 2 |
| İK-05 | Tavsiye zinciri izlenir | FK (öz-ilişki) | fk_uye_tavsiye_eden | T-13a |
| İK-06 | Ücret aralıkları çakışmaz | EXCLUDE | ex_paket_ucreti_aralik | T-06a, T-06b |
| İK-07 | Denetim izi | Tetikleyici + CHECK | denetim_izi, ck_denetim_izi_deger; tetikleyici Aşama 2 | Aşama 2 |
| İK-08 | Salon numarası şube içinde tekil | PRIMARY KEY + FK | pk_salon, fk_salon_sube | T-08a, T-08b |
| İK-09 | Salon çakışması | EXCLUDE | ex_ders_oturumu_salon | T-09a, T-09b |
| İK-10 | Oturum süresi 30 dk – 3 saat | CHECK | ck_ders_oturumu_sure | T-10a, T-10b |
| İK-11 | Oturum başına tek rezervasyon | PRIMARY KEY | pk_rezervasyon | T-11a, T-11b |
| İK-12 | Bekleme sırası tekil ve tutarlı | Kısmi UNIQUE indeks + CHECK | uq_rezervasyon_bekleme, ck_rezervasyon_sira | T-12a, T-12b, T-12c |
| İK-13 | Kendini tavsiye yok | CHECK | ck_uye_kendini_tavsiye | T-13a, T-13b |
| İK-13 | Zincirde döngü yok | Tetikleyici | Aşama 2 | Aşama 2 |
| İK-14 | E-posta tekil (harf duyarsız) | UNIQUE ifade indeksi | uq_kisi_eposta | T-14a, T-14b |
| İK-15 | Üyelik dönemleri çakışmaz | EXCLUDE | ex_uyelik_aralik | T-15a, T-15b |
| İK-16 | Dondurma aralıkları çakışmaz | EXCLUDE | ex_uyelik_dondurma_aralik | T-16a, T-16b |
| İK-16 | Dondurma üyelik süresi içinde | Tetikleyici | Aşama 2 | Aşama 2 |
| İK-17 | Her kişi üye ya da eğitmen | Ertelenmiş kısıt tetikleyicisi | Aşama 2 | Aşama 2 |
| İK-18 | İptal zamanı tutarlılığı | CHECK | ck_rezervasyon_iptal | T-18a, T-18b |
| İK-18 | Talep ve iptal oturumdan önce | Tetikleyici | Aşama 2 | Aşama 2 |
