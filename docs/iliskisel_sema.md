# Ç3 · ER modelinden ilişkisel şemaya dönüşüm

Birincil anahtar **kalın**, yabancı anahtar *eğik* yazılmıştır.

## Adım 1 · Güçlü varlıklar

| Varlık | Tablo |
|---|---|
| Kişi | kisi(**kisi_id**, ad, soyad, eposta, dogum_tarihi). Bileşik nitelik ad_soyad, bileşenleri olan ad ve soyad sütunlarına açıldı. |
| Şube | sube(**sube_id**, ad, il, acilis_tarihi) |
| Üyelik paketi | uyelik_paketi(**paket_id**, ad, kapsam, sure_ay, aktif) |
| Üyelik | uyelik(**uyelik_id**, satis_tarihi, baslangic_tarihi, bitis_tarihi) |
| Branş | brans(**brans_id**, ad, aciklama) |
| Grup dersi | grup_dersi(**ders_id**, ad, seviye) |
| Ders oturumu | ders_oturumu(**oturum_id**, baslangic, bitis, kontenjan) |
| Turnike girişi | turnike_girisi(**giris_id**, giris_zamani) |

## Adım 2 · Zayıf varlıklar
Sahibinin anahtarı ile kısmi anahtar birlikte birincil anahtar olur.

| Zayıf varlık | Sahibi | Tablo |
|---|---|---|
| Salon | Şube | salon(***sube_id*, salon_no**, ad, kapasite) |
| Üyelik dondurma | Üyelik | uyelik_dondurma(***uyelik_id*, sira_no**, baslangic_tarihi, bitis_tarihi) |
| Paket ücreti | Üyelik paketi | paket_ucreti(***paket_id*, baslangic_tarihi**, bitis_tarihi, ucret) |

## Adım 3 · 1:1 ilişkiler
Modelde 1:1 ilişki yoktur; bu adımda tablo ya da sütun oluşmadı.

## Adım 4 · 1:N ilişkiler
"Bir" tarafının anahtarı "çok" tarafına yabancı anahtar olarak eklendi.

| İlişki | Eklenen yabancı anahtar |
|---|---|
| Üye, üyeliğe sahiptir | uyelik.*uye_id* |
| Üyelik bir pakettendir | uyelik.*paket_id* |
| Üyelik bir şubeye bağlıdır | uyelik.*sube_id* |
| Üye, üyeyi tavsiye eder (öz-ilişki) | uye.*tavsiye_eden_uye_id* (NULL olabilir: katılım (0,1)) |
| Üye turnikeden geçer / geçiş şubede olur | turnike_girisi.*uye_id*, turnike_girisi.*sube_id* |
| Ders bir branştadır | grup_dersi.*brans_id* |
| Oturum bir derstendir | ders_oturumu.(*ders_id, brans_id*) |
| Eğitmen oturumu verir | ders_oturumu.(*egitmen_id, brans_id*) → egitmen_brans |
| Oturum salonda yapılır | ders_oturumu.(*sube_id, salon_no*) |

`ders_oturumu.brans_id` ER modelinde yoktur. Eğitmenin yetkisini bildirimsel kısıtla denetlemek için eklenmiş bilinçli bir denormalizasyondur (KG-05).

## Adım 5 · M:N ilişkiler

| İlişki | Tablo |
|---|---|
| Eğitmen, branşta yetkindir | egitmen_brans(***egitmen_id*, *brans_id***, yetki_tarihi) |
| Üye, oturuma rezervasyon yapar | rezervasyon(***uye_id*, *oturum_id***, durum, sira_no, talep_zamani, iptal_zamani) |

## Adım 6 · Çok değerli nitelikler

| Nitelik | Tablo |
|---|---|
| Kişi.telefon | kisi_telefon(***kisi_id*, telefon**) |

## Adım 7 · n-li ilişkiler
Modelde üç ya da daha çok varlığı bağlayan ilişki yoktur; tablo oluşmadı.

## EER · Uzmanlaşmanın eşlenmesi
Seçilen: üst tip ve her alt tip için ayrı tablo. uye(***uye_id***, kayit_tarihi) ve egitmen(***egitmen_id***, ise_baslama_tarihi) anahtarlarını `kisi` tablosundan alır.

- Uzmanlaşma örtüşendir: aynı kisi_id iki alt tabloda da bulunabilir. Yalnız alt tip tabloları kurulsaydı hem üye hem eğitmen olan kişinin adı iki yerde yinelenirdi.
- Tek tablo ve tür bayrakları seçilseydi alt tipe özgü sütunlar NULL kalır, `uyelik` gibi tablolar yalnız üyelere bağlanamazdı.
- Tam katılım (her kişi en az bir alt tipte) yabancı anahtarla ifade edilemez; ertelenmiş kısıt tetikleyicisi `tg_kisi_alt_tip` ile sağlanır (İK-17).

## Sonuç
Modelden gelen 16 tablo vardır: 8 güçlü varlık, 3 zayıf varlık, 2 alt tip, 2 M:N ilişki, 1 çok değerli nitelik. `denetim_izi` modelin değil İK-07'nin gerektirdiği teknik tablodur; toplam 17 tablo.
