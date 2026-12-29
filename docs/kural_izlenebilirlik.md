# Kural izlenebilirlik tablosu

Testler `tests/kural_testleri.sql` dosyasındadır. İK-01 – İK-18 kurallarının hepsi veri tabanında sağlanır; "sağlanmadı" kaydı yoktur. Tetikleyici hataları İK numarasını taşır (İK-03 → IK003).

| İK | Kural (kısa) | Mekanizma | Nesne | Olumlu | Olumsuz |
|---|---|---|---|---|---|
| İK-01 | Geçerli ve şubeyi kapsayan üyelik olmadan giriş ve rezervasyon yok | BEFORE tetikleyici | tg_turnike_uyelik, tg_rezervasyon_ekle (uyelik_denetle) | T-01a, T-01d, T-01e | T-01b, T-01c, T-01g |
| İK-02 | Kontenjan, bekleme listesi, otomatik kayıt | Tetikleyici + satır kilidi | tg_rezervasyon_ekle, tg_rezervasyon_degistir, tg_rezervasyon_iptal, tg_rezervasyon_sil, tg_oturum_kontenjan | T-02a, T-02c | T-02b |
| İK-03 | 30 günde 3 ceza, 7 gün engel | BEFORE INSERT tetikleyici | tg_rezervasyon_ekle (ceza_engeli_bitisi, v_ceza) | T-03a, T-03c | T-03b |
| İK-04 | Eğitmen çakışması | EXCLUDE | ex_ders_oturumu_egitmen | T-04a | T-04b |
| İK-04 | Eğitmenin branş yetkisi | Bileşik FK | fk_ders_oturumu_yetki, fk_ders_oturumu_ders | T-04c | T-04d |
| İK-05 | Yılda en çok 30 gün dondurma; dondurulmuşken giriş yok | CHECK + tetikleyici | ck_uyelik_dondurma_aralik, tg_dondurma_denetle, uyelik_denetle | T-05a, T-05d | T-05c, T-05e |
| İK-05 | Dondurulan gün bitişe eklenir | Tetikleyici (türetilmiş alan) | tg_dondurma_uzat, tg_uyelik_bitis | T-05b, T-05f | elle değer yazılamaz, tetikleyici üzerine yazar |
| İK-05 | Tavsiye zinciri izlenir | FK (öz-ilişki) | fk_uye_tavsiye_eden; sorgu Q11 | T-13a | T-13b, T-13d |
| İK-06 | Ücret aralıkları çakışmaz | EXCLUDE | ex_paket_ucreti_aralik | T-06a | T-06b |
| İK-06 | Geçmiş işlem, o günkü ücretle | Tetikleyici + görünüm | tg_uyelik_bitis, v_uyelik_satis | T-06c | T-06d |
| İK-07 | Denetim izi (uyelik, rezervasyon, paket_ucreti) | AFTER tetikleyici + CHECK | tg_denetim, ck_denetim_izi_deger | T-07a, T-07b | T-07c |
| İK-08 | Salon numarası şube içinde tekil | PRIMARY KEY + FK | pk_salon, fk_salon_sube | T-08a | T-08b |
| İK-09 | Salon çakışması | EXCLUDE | ex_ders_oturumu_salon | T-09a | T-09b |
| İK-10 | Oturum 30 dakika – 3 saat | CHECK | ck_ders_oturumu_sure | T-10a | T-10b |
| İK-11 | Oturum başına tek rezervasyon, iptal geri alınamaz | PRIMARY KEY + tetikleyici | pk_rezervasyon, tg_rezervasyon_degistir | T-11a | T-11b, T-11c |
| İK-12 | Bekleme sırası tekil ve tutarlı | Kısmi UNIQUE indeks + CHECK | uq_rezervasyon_bekleme, ck_rezervasyon_sira | T-12a | T-12b, T-12c |
| İK-13 | Kendini tavsiye yok, döngü yok | CHECK + tetikleyici | ck_uye_kendini_tavsiye, tg_uye_tavsiye_dongu | T-13a, T-13c | T-13b, T-13d |
| İK-14 | E-posta tekil (harf duyarsız) | UNIQUE ifade indeksi | uq_kisi_eposta | T-14a | T-14b |
| İK-15 | Üyelik dönemleri çakışmaz | EXCLUDE | ex_uyelik_aralik | T-15a | T-15b |
| İK-16 | Dondurmalar çakışmaz, üyelik süresi içindedir | EXCLUDE + tetikleyici | ex_uyelik_dondurma_aralik, tg_dondurma_denetle | T-16a | T-16b, T-16c |
| İK-17 | Her kişi üye ya da eğitmen | Ertelenmiş kısıt tetikleyicisi | tg_kisi_alt_tip, tg_uye_alt_tip, tg_egitmen_alt_tip | T-17a | T-17b, T-17c |
| İK-18 | Talep ve iptal oturumdan önce, iptal zamanı tutarlı | CHECK + tetikleyici | ck_rezervasyon_iptal, tg_rezervasyon_ekle, tg_rezervasyon_degistir | T-18a | T-18b, T-18c, T-18d |

## Kural numarası taşımayan testler

| Konu | Nesne | Testler |
|---|---|---|
| Güncellenebilir görünüm, WITH CHECK OPTION | v_satistaki_paket | T-V1a, T-V1b |
| Çok adımlı işlem hatada tamamen geri alınır | uye_kaydet | T-İ1a – T-İ1d |
| Çok adımlı işlem hatada tamamen geri alınır | ucret_degistir | T-İ2a, T-İ2b |

`tests/veri_denetimi.sql`, tetikleyicilerden önce yüklenen V3 verisinin de aynı kuralları sağladığını V5 sonrasında sayarak denetler.
