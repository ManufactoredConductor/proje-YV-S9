# Ç4 · Normalizasyon

## 1. Tabloların normal formu

Bir tablo, aşikâr olmayan her fonksiyonel bağımlılığın (FB) sol tarafı süper anahtarsa BCNF'dedir. EXCLUDE kısıtları da aday anahtar doğurur: bir üyenin aynı gün başlayan iki üyeliği olamayacağı için (uye_id, baslangic_tarihi) uyelik satırını belirler.

| Tablo | Aday anahtarlar | Fonksiyonel bağımlılıklar | Sonuç |
|---|---|---|---|
| kisi | {kisi_id} | kisi_id → ad, soyad, eposta, dogum_tarihi. eposta boş olabildiği için birincil anahtar adayı değildir; dolu olduğu satırlarda satırın tamamını belirler. | BCNF |
| salon | {sube_id, salon_no} | sube_id, salon_no → ad, kapasite. Salon adları şubeler arasında yinelenir, ad tek başına hiçbir şeyi belirlemez. | BCNF |
| paket_ucreti | {paket_id, baslangic_tarihi}, {paket_id, bitis_tarihi} | Her aday anahtar kalan sütunları belirler. ucret → paket_id geçerli değildir: iki paketin ücreti aynı olabilir. | BCNF |
| uyelik | {uyelik_id}, {uye_id, baslangic_tarihi}, {uye_id, bitis_tarihi} | Her aday anahtar kalan sütunları belirler. paket_id, baslangic_tarihi → bitis_tarihi geçerli değildir, çünkü dondurma bitişi üyeliğe göre değiştirir. | BCNF |
| rezervasyon | {uye_id, oturum_id} | uye_id, oturum_id → durum, sira_no, talep_zamani, iptal_zamani. (oturum_id, sira_no) yalnız bekleyen satırlarda tekildir, bütün tablo için anahtar değildir. | BCNF |
| ders_oturumu | {oturum_id}, {egitmen_id, baslangic}, {egitmen_id, bitis}, {sube_id, salon_no, baslangic}, {sube_id, salon_no, bitis} | Her aday anahtar kalan sütunları belirler. Ayrıca **ders_id → brans_id**. | 2NF (bilinçli) |

### ders_oturumu neden 3NF'de değil?

`ders_id` süper anahtar değildir ve `brans_id` hiçbir aday anahtarın parçası değildir. Bu yüzden ders_id → brans_id geçişli bir bağımlılıktır ve 3NF'yi bozar. BCNF için `brans_id` sütununu silmek yeterlidir; bilgi zaten `grup_dersi` tablosundadır.

Sütun, İK-04'ü (eğitmen yalnız yetkin olduğu branşta ders verir) bildirimsel kısıtla sağlamak için tutulur: (egitmen_id, brans_id) → egitmen_brans. Bu yinelemenin güncelleme anomalisi doğurması bileşik yabancı anahtarla engellenir: (ders_id, brans_id) → grup_dersi. Oturumdaki branş dersin branşından farklı yazılamaz, oturumu olan dersin branşı da değiştirilemez. Tutarlılığı kısıt koruduğu için ayrıca tetikleyici gerekmez (KG-05).

### Saklanan türetilmiş değer

`uyelik.bitis_tarihi` = başlangıç + paket süresi + dondurulan gün. Bu bağımlılık tek tablonun içinde değildir, üç tabloya yayılır; bu yüzden tablonun normal formunu bozmaz ama yine de yinelenen bilgidir. Tutarlılığını `tg_uyelik_bitis` ve `tg_dondurma_uzat` korur (T-05b, T-05f).

## 2. Üyelik satış fişinin ayrıştırılması

### 2.1 Normalleştirilmemiş hâl

Veri tabanındaki 175 numaralı üyeliğin fişi:

| Alan | Değer |
|---|---|
| fis_no | 175 |
| satis_tarihi | 2025-08-26 |
| sube_ad, sube_il | Meydan, Trabzon |
| uye_no, ad, soyad | 63, Çağla, Demir |
| {telefon} | +905550000631; +905550000632 |
| paket_ad, kapsam, sure_ay | Öğrenci Tek Şube 3 Ay, tek_sube, 3 |
| ucret | 2540.00 |
| baslangic, bitis | 2025-08-28, 2025-12-14 |
| {sira_no, d_baslangic, d_bitis} | (1, 2025-09-12, 2025-09-17); (2, 2025-10-08, 2025-10-18) |

Süslü ayraç içindekiler yinelenen gruptur. Bir hücrede birden çok değer olduğu için tablo 1NF'de değildir.

### 2.2 Bağımlılıklar

| No | Bağımlılık |
|---|---|
| F1 | fis_no → satis_tarihi, baslangic, bitis, sube_ad, uye_no, paket_ad |
| F2 | sube_ad → sube_il |
| F3 | uye_no → ad, soyad |
| F4 | paket_ad → kapsam, sure_ay |
| F5 | paket_ad, satis_tarihi → ucret |
| F6 | fis_no, sira_no → d_baslangic, d_bitis |
| ÇB1 | uye_no →→ telefon (çok değerli bağımlılık) |

### 2.3 1NF

Yinelenen gruplar satırlara açılır. 2 telefon ve 2 dondurma 4 satır üretir; anahtar **{fis_no, telefon, sira_no}** olur. Ücret 4 kez yazılır: birini düzeltip diğerini unutmak güncelleme anomalisidir. Dondurması olmayan fiş de anahtarın bir parçası boş kaldığı için yazılamaz (ekleme anomalisi).

### 2.4 2NF

Anahtarın bir parçasına bağlı sütunlar ayrılır (F1 ve F6 kısmi bağımlılıktır).

- FIS1(**fis_no**, satis_tarihi, baslangic, bitis, sube_ad, sube_il, uye_no, ad, soyad, paket_ad, kapsam, sure_ay, ucret)
- DONDURMA(**fis_no, sira_no**, d_baslangic, d_bitis)
- FIS_TELEFON(**fis_no, telefon**)

### 2.5 3NF

FIS1 içinde F2, F3, F4 ve F5 geçişlidir: şube ili fişe değil şubeye bağlıdır.

- SUBE(**sube_ad**, sube_il)
- UYE(**uye_no**, ad, soyad)
- PAKET(**paket_ad**, kapsam, sure_ay)
- UCRET(**paket_ad, satis_tarihi**, ucret)
- FIS(**fis_no**, satis_tarihi, baslangic, bitis, sube_ad, uye_no, paket_ad)
- DONDURMA değişmez.
- FIS_TELEFON yerine UYE_TELEFON(**uye_no, telefon**): telefon fişe değil üyeye aittir (ÇB1). Aksi hâlde aynı üyenin her fişinde telefonları yinelenirdi.

### 2.6 BCNF

Her tabloda aşikâr olmayan her FB'nin sol tarafı anahtardır: F1 FIS'te, F2 SUBE'de, F3 UYE'de, F4 PAKET'te, F5 UCRET'te, F6 DONDURMA'da. FIS'in ikinci aday anahtarı olan {uye_no, baslangic} de süper anahtardır. Tabloların hepsi BCNF'dedir.

### 2.7 Kayıpsız mı, bağımlılık koruyucu mu?

- **Kayıpsızdır.** İkiye bölmenin her adımında ortak sütunlar parçalardan birinin anahtarıdır: FIS ∩ SUBE = {sube_ad}, FIS ∩ UYE = {uye_no}, FIS ∩ PAKET = {paket_ad}, FIS ∩ UCRET = {paket_ad, satis_tarihi}, FIS ∩ DONDURMA = {fis_no}. Telefonda ortak sütun uye_no'dur ve bölme ÇB1'e dayanır. Dondurması ya da telefonu olmayan fişi geri kurarken dış birleştirme kullanılır.
- **Bağımlılık koruyucudur.** F1–F6'nın her biri tek bir tablonun içinde kalır, denetimi için birleştirme gerekmez.

### 2.8 Şemadaki karşılığı

| Ayrıştırma | Şemadaki tablo | Fark |
|---|---|---|
| FIS | uyelik | Adlar yerine sube_id, paket_id |
| SUBE | sube | Yapay anahtar; ad UNIQUE |
| UYE, UYE_TELEFON | kisi ve uye, kisi_telefon | Uzmanlaşma nedeniyle ad kisi tablosunda |
| PAKET | uyelik_paketi | Yapay anahtar; ad UNIQUE |
| UCRET | paket_ucreti | Her gün için bir satır yerine geçerlilik aralığı; aralıklar çakışmadığı için F5 korunur |
| DONDURMA | uyelik_dondurma | Aynı |
