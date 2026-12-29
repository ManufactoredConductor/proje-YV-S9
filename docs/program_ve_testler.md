# Ç8 · Görünümler ve programlanabilirlik

| Nesne | Tür | Görevi |
|---|---|---|
| v_satistaki_paket | Güncellenebilir görünüm, WITH CHECK OPTION | Yalnız satıştaki paketleri gösterir; aktif olmayan paket yazılmasını reddeder |
| v_ceza | Görünüm | Geç iptal ve gelmemeleri türetir (İK-03) |
| v_uyelik_satis | Görünüm | Üyeliği satış günündeki ücretle gösterir (İK-06) |
| mv_sube_aylik_doluluk | Somutlaştırılmış görünüm | Şubelerin aylık doluluğu; gecelik REFRESH … CONCURRENTLY (KG-16) |
| paket_ucreti_bul, uyelik_denetle, ceza_engeli_bitisi | Fonksiyon | Tetikleyici ve sorguların ortak denetimleri |
| uye_kaydet | Fonksiyon | Kişi, üye ve üyelik kaydını birlikte açar |
| ucret_degistir | Prosedür | Açık ücret aralığını kapatır, yenisini açar |

| Tetikleyici | Tür | Görevi |
|---|---|---|
| tg_rezervasyon_ekle, tg_rezervasyon_degistir | Kural | Üyelik, ceza, kontenjan ve zaman denetimi; durumu ve sırayı belirler |
| tg_rezervasyon_iptal, tg_rezervasyon_sil, tg_oturum_kontenjan | Kural | Yer açılınca listenin başındaki üyeyi kaydeder |
| tg_turnike_uyelik, tg_dondurma_denetle, tg_uye_tavsiye_dongu | Kural | İK-01, İK-05, İK-13, İK-16 |
| tg_kisi_alt_tip, tg_uye_alt_tip, tg_egitmen_alt_tip | Kural, COMMIT'te | İK-17 |
| tg_uyelik_bitis, tg_dondurma_uzat | Türetilmiş alan | uyelik.bitis_tarihi değerini tutarlı tutar |
| tg_denetim | Denetim kaydı | Üç tabloda eski ve yeni değeri JSONB olarak yazar (İK-07) |

Kontenjan kuralı neden bildirimsel kısıtla yazılamaz? CHECK yalnız kendi satırını görür; kontenjan ise aynı oturumun öteki satırlarının sayısına bağlıdır. Tetikleyicinin özü:

```sql
  SELECT * INTO v_oturum FROM ders_oturumu WHERE oturum_id = NEW.oturum_id FOR UPDATE;
  -- ... üyelik, ceza ve zaman denetimleri ...
  SELECT count(*) FILTER (WHERE durum IN ('kayitli', 'katildi', 'gelmedi')), coalesce(max(sira_no), 0) + 1
    INTO v_dolu, v_sira FROM rezervasyon WHERE oturum_id = NEW.oturum_id;
  NEW.iptal_zamani := NULL;
  IF v_dolu < v_oturum.kontenjan THEN
    NEW.durum := 'kayitli';   NEW.sira_no := NULL;
  ELSE
    NEW.durum := 'beklemede'; NEW.sira_no := v_sira;
  END IF;
```

# Ç9 · İşlemler ve kural testleri

Testler tek transaction içinde çalışır ve geri alınır. Her olumsuz test beklenen SQLSTATE değerini ve kısıt adını denetler. İhlal kabul edilirse TF000 koduyla durur; WHEN OTHERS kullanılmaz.

Çok adımlı işlem `uye_kaydet`, üç tabloya sırayla yazar. T-İ1a'da paketin o tarihte ücreti olmadığı için üçüncü adım IK006 hatası verir. T-İ1b, ilk iki adımın yazdığı kişi ve üye satırlarının da kalmadığını gösterir. Aynı sınama `ucret_degistir` için T-İ2a ve T-İ2b'dedir.

Çalıştırma çıktısı (68 test; satır başına birden çok test):

```
T-01a ✓                                       T-01b ✓ IK001                                 
T-01c ✓ IK001                                 T-01d ✓                                       
T-01e ✓                                       T-01f ✓                                       
T-01g ✓ IK001                                 T-02a ✓                                       
T-02b ✓ IK002                                 T-12a ✓                                       
T-12b ✓ 23505 uq_rezervasyon_bekleme          T-12c ✓ 23514 ck_rezervasyon_sira             
T-02c ✓                                       T-03a ✓                                       
T-03b ✓ IK003                                 T-03c ✓                                       
T-04a ✓                                       T-04b ✓ 23P01 ex_ders_oturumu_egitmen         
T-04c ✓                                       T-04d ✓ 23503 fk_ders_oturumu_yetki           
T-05a ✓                                       T-05b ✓                                       
T-05c ✓ IK005                                 T-05d ✓                                       
T-05e ✓ IK005                                 T-05f ✓                                       
T-06a ✓                                       T-06b ✓ 23P01 ex_paket_ucreti_aralik          
T-06c ✓                                       T-06d ✓ IK006                                 
T-07a ✓                                       T-07b ✓                                       
T-07c ✓ 23514 ck_denetim_izi_deger            T-08a ✓                                       
T-08b ✓ 23505 pk_salon                        T-09a ✓                                       
T-09b ✓ 23P01 ex_ders_oturumu_salon           T-10a ✓                                       
T-10b ✓ 23514 ck_ders_oturumu_sure            T-11a ✓                                       
T-11b ✓ 23505 pk_rezervasyon                  T-11c ✓ IK011                                 
T-13a ✓                                       T-13b ✓ 23514 ck_uye_kendini_tavsiye          
T-13c ✓                                       T-13d ✓ IK013                                 
T-14a ✓                                       T-14b ✓ 23505 uq_kisi_eposta                  
T-15a ✓                                       T-15b ✓ 23P01 ex_uyelik_aralik                
T-16a ✓                                       T-16b ✓ 23P01 ex_uyelik_dondurma_aralik       
T-16c ✓ IK016                                 T-17a ✓                                       
T-17b ✓ IK017                                 T-17c ✓ IK017                                 
T-18a ✓                                       T-18b ✓ 23514 ck_rezervasyon_iptal            
T-18c ✓ IK018                                 T-18d ✓ IK018                                 
T-V1a ✓                                       T-V1b ✓ 44000                                 
T-İ1a ✓ IK006                                T-İ1b ✓                                      
T-İ1c ✓                                      T-İ1d ✓                                      
T-İ2a ✓ 23514 ck_paket_ucreti_tutar          T-İ2b ✓                                      
```

Kuralların mekanizma ve testlerle eşleşmesi Ek A'dadır.
