# Karar günlüğü

Kayıtlar kararın yazıldığı günün tarihini taşır ve sonradan düzenlenmez. Yapay zekâ desteği `docs/yz_beyani.md` dosyasında beyan edilir.

## KG-01 · 2026-12-29 · İK-06 ve İK-07 için varyasyon kurallarının seçimi
- Seçenekler: Atamayı beklemek; kuralları geçici olarak seçip ilerlemek
- Seçilen: V2 (ücret geçmişi) ve V4 (denetim izi), geçici
- Gerekçe: Bu iki kuralı ders sorumlusu atamadı, atama gelmediği için geçici olarak ben seçtim. İkisi de üyelik ve rezervasyon akışına doğal olarak oturuyor.
- Bedeli: Farklı bir çift atanırsa İK-06 ve İK-07 ile bunların nesneleri ve testleri değişecek.
- Yazan: Yusuf Veisoğlu

## KG-02 · 2026-12-29 · Belirsiz kuralların yorumu: ceza ve bekleme listesi
- Seçenekler: Cezayı ayrı tabloda saklamak ya da rezervasyondan türetmek; 7 günü takvim haftası ya da son cezadan itibaren saymak
- Seçilen: Ceza rezervasyondan türetilir; 30 gün içindeki 3. cezanın anından itibaren 7 gün engel uygulanır
- Gerekçe: Ceza zaten durum, iptal_zamani ve oturumun başlangıcından hesaplanır; ayrıca saklamak tutarsızlık riski getirir. Bekleme listesinden çıkmak ceza sayılmaz: iptal satırında sira_no doluysa üye listeden çıkmıştır.
- Bedeli: Her rezervasyonda son cezalar yeniden hesaplanır.
- Yazan: Yusuf Veisoğlu

## KG-03 · 2026-12-29 · İptal edilen oturuma yeniden kayıt
- Seçenekler: PK (uye_id, oturum_id); ayrı rezervasyon_id ile kısmi benzersizlik
- Seçilen: PK (uye_id, oturum_id)
- Gerekçe: Rezervasyon bir M:N ilişkidir ve bu çift onu tek başına belirler. İptal edilen oturuma aynı üyenin yeniden kaydolamaması, listeyi iptal edip yeniden girerek oynamayı da önler.
- Bedeli: Fikrini değiştiren üye aynı oturuma dönemez.
- Yazan: Yusuf Veisoğlu

## KG-04 · 2026-12-29 · Eğitmen ve salon çakışmasının denetimi
- Seçenekler: EXCLUDE; BEFORE tetikleyicisi
- Seçilen: btree_gist uzantısı ile EXCLUDE, tstzrange(baslangic, bitis)
- Gerekçe: EXCLUDE eşzamanlı eklemelerde de doğru çalışır; tetikleyici diğer işlemin henüz onaylanmamış satırını göremez. Aralık [) olduğu için 10.00'da biten oturumun ardından 10.00'da yenisi başlayabilir.
- Bedeli: Uzantı gerekir; GiST indeksi eklemeyi B-ağacına göre yavaşlatır.
- Yazan: Yusuf Veisoğlu

## KG-05 · 2026-12-29 · Branş yetkisinin denetimi ve brans_id denormalizasyonu
- Seçenekler: Tetikleyici; ders_oturumu içinde brans_id tutup iki bileşik FK kullanmak
- Seçilen: ders_oturumu(egitmen_id, brans_id) → egitmen_brans ve ders_oturumu(ders_id, brans_id) → grup_dersi
- Gerekçe: Kural bildirimsel kısıtla sağlanır ve ters yönde de korunur: oturumu olan bir yetki silinemez. İkinci bileşik FK, yinelenen brans_id değerinin dersin branşından farklı olmasını engeller.
- Bedeli: ders_oturumu BCNF'de değildir (ders_id → brans_id) ve grup_dersi üzerinde fazladan UNIQUE(ders_id, brans_id) gerekir.
- Yazan: Yusuf Veisoğlu

## KG-06 · 2026-12-29 · Kişi uzmanlaşmasının eşlenmesi
- Seçenekler: Tek tablo ve tür bayrakları; yalnız alt tip tabloları; üst tip ve alt tip tabloları
- Seçilen: kisi, uye ve egitmen için ayrı tablolar
- Gerekçe: Uzmanlaşma örtüşen olduğu için kişi bilgisi bir kez saklanır; diğer tablolar doğrudan uye ya da egitmen tablosuna bağlanabilir.
- Bedeli: Üyenin adını okumak için her zaman bir birleştirme gerekir; tam katılım için tetikleyici gerekir.
- Yazan: Yusuf Veisoğlu

## KG-07 · 2026-12-29 · Yabancı anahtar eylemleri
- Seçenekler: RESTRICT, CASCADE, SET NULL
- Seçilen ve gerekçe:

| Yabancı anahtar | ON DELETE | Gerekçe |
|---|---|---|
| fk_uye_kisi, fk_egitmen_kisi | CASCADE | Alt tip, üst tip olmadan var olamaz. Hareketi olan üyede alttaki RESTRICT silmeyi yine durdurur. |
| fk_kisi_telefon_kisi | CASCADE | Telefon kişinin niteliğidir, tek başına anlamı yoktur. |
| fk_uye_tavsiye_eden | SET NULL | Tavsiye eden ayrılınca tavsiye edilen üye kalmalıdır. |
| fk_uyelik_dondurma_uyelik | CASCADE | Dondurma üyeliğin parçasıdır. |
| fk_egitmen_brans_egitmen | CASCADE | Eğitmen giderse yetkisi de gider; ders vermiş eğitmeni fk_ders_oturumu_yetki korur. |
| fk_paket_ucreti_paket, fk_uyelik_paket | RESTRICT | Satılmış paket ve ücret geçmişi mali kayıttır. Satıştan kaldırmak için aktif = false kullanılır. |
| fk_uyelik_uye, fk_rezervasyon_uye, fk_turnike_girisi_uye | RESTRICT | Hareket geçmişi raporların kaynağıdır, yanlışlıkla silinmemelidir. |
| fk_rezervasyon_oturum | RESTRICT | Rezervasyonu olan oturum silinirse ceza geçmişi kaybolur. |
| fk_ders_oturumu_ders, fk_ders_oturumu_yetki, fk_ders_oturumu_salon | RESTRICT | Oturumun dersi, yetkisi ya da salonu altından çekilemez. |
| fk_salon_sube, fk_uyelik_sube, fk_turnike_girisi_sube, fk_grup_dersi_brans, fk_egitmen_brans_brans | RESTRICT | Ana kayıtlar, bağlı kayıt varken silinmez. |

- ON UPDATE: Anahtarların çoğu GENERATED ALWAYS kimliktir ve değişmez, bu yüzden RESTRICT. Tek istisna fk_ders_oturumu_salon: salonlar yeniden numaralanabilir, CASCADE oturumları izletir.
- Bedeli: Bir üyeyi tamamen silmek için önce rezervasyon ve üyelik kayıtlarının ayrıca ele alınması gerekir.
- Yazan: Yusuf Veisoğlu

## KG-08 · 2026-12-29 · Paket ücretinin saklanması
- Seçenekler: uyelik_paketi içinde güncel ücret; satış anında uyelik içine kopyalamak; ayrı geçmiş tablosu
- Seçilen: paket_ucreti(paket_id, baslangic_tarihi, bitis_tarihi, ucret); güncel ücret satırında bitis_tarihi NULL
- Gerekçe: Ücret tek yerde durur; raporlar üyeliğin satış tarihindeki satırı bulur. Çakışmayı daterange üzerinde EXCLUDE engeller. numeric(10,2) kuruşu kesin tutar.
- Bedeli: Ücret her raporda tarih koşullu birleştirmeyle bulunur; geçmiş ücreti düzeltmek eski raporları değiştirir.
- Yazan: Yusuf Veisoğlu

## KG-09 · 2026-12-29 · Üyelik bitiş tarihinin saklanması
- Seçenekler: Her sorguda başlangıç, süre ve dondurmalardan hesaplamak; sütunda saklamak
- Seçilen: uyelik.bitis_tarihi saklanır, dondurma tetikleyicisi günceller (Aşama 2)
- Gerekçe: Üyelik çakışması EXCLUDE ile denetlenir ve bu kısıt yalnız satırın kendi sütunlarını görür. Turnike denetimi de tek satır okur.
- Bedeli: Türetilmiş değerdir, tutarlılığı tetikleyiciye bağlıdır. Uzama sonraki üyelikle çakışırsa dondurma reddedilir; önce sonraki üyelik ötelenmelidir.
- Yazan: Yusuf Veisoğlu

## KG-10 · 2026-12-29 · Dondurmada 'yıl' ve gün sayımı
- Seçenekler: Üyelik yılı; takvim yılı; kayan 12 ay
- Seçilen: Takvim yılı, üyelik başına; iki uç gün de sayılır
- Gerekçe: Üyeye anlatması ve denetlemesi en kolay tanımdır. Yıl sonunu aşan dondurmanın günleri ait oldukları yıla yazılır.
- Bedeli: Üye aralık ve ocakta art arda dondurarak 30 günden uzun ara verebilir.
- Yazan: Yusuf Veisoğlu

## KG-11 · 2026-12-29 · Zaman ve saat dilimi
- Seçenekler: timestamp; timestamptz
- Seçilen: timestamptz; veri tabanının varsayılan dilimi Europe/Istanbul
- Gerekçe: Anlar tek anlamlı saklanır. 'O gün geçerli üyelik' kuralı yerel güne bağlı olduğu için dilim kur.sql ile sabitlenir ve sunucunun ayarından etkilenmez. Üyelik ve ücret gün düzeyinde olduğu için date kullanır.
- Bedeli: Başka dilimde şube açılırsa yerel gün hesabı şubeye göre yapılmalıdır.
- Yazan: Yusuf Veisoğlu

## KG-12 · 2026-12-29 · Rezervasyon verisinin üretimi
- Seçenekler: Tek generate_series sorgusuyla rastgele durum atamak; talep, iptal ve yoklama olaylarını zaman sırasıyla işlemek
- Seçilen: Zaman sıralı olay döngüsü, sabit setseed
- Gerekçe: Tetikleyiciler V5'te geldiği için V3 verisinin kontenjan, sıra ve ceza kurallarını kendiliğinden sağlaması gerekir. Rastgele durum atamak bunu bozardı. Sonuç tests/veri_denetimi.sql ile denetlenir.
- Bedeli: Üretim betiği uzundur ve kural mantığını V5 ile yineler.
- Yazan: Yusuf Veisoğlu

## KG-13 · 2026-12-29 · Kontenjanın eşzamanlı isteklerde korunması
- Seçenekler: Kilitsiz sayım; oturum satırını FOR UPDATE ile kilitlemek; SERIALIZABLE yalıtım ve yeniden deneme
- Seçilen: Rezervasyon tetikleyicisi oturum satırını FOR UPDATE ile kilitler
- Gerekçe: READ COMMITTED altında iki istek aynı boş yeri görebilir. Kilit, aynı oturuma gelen istekleri sıraya sokar; farklı oturumlar birbirini beklemez.
- Bedeli: Çok istenen bir oturumda istekler tek tek işlenir.
- Yazan: Yusuf Veisoğlu

## KG-14 · 2026-12-29 · Rezervasyon durumunu kimin belirleyeceği
- Seçenekler: Durumu uygulamanın göndermesi ve tetikleyicinin denetlemesi; durumu tetikleyicinin belirlemesi
- Seçilen: INSERT'te durum ve sıra numarasını tetikleyici belirler, gönderilen değer yok sayılır
- Gerekçe: İstek anında yer olup olmadığını yalnız kilidi tutan tetikleyici güvenle bilir. Yer açılınca bekleyen, aynı işlem içinde kaydedilir.
- Bedeli: Geçmiş bir oturuma doğrudan 'katildi' satırı eklenemez; önce kayıt, sonra güncelleme gerekir. Listeden kaydedilen üyenin üyeliği yeniden denetlenmez, istek anındaki denetim geçerlidir.
- Yazan: Yusuf Veisoğlu

## KG-15 · 2026-12-29 · Denetim izinin kapsamı ve biçimi
- Seçenekler: Her tablo için ayrı geçmiş tablosu; tek genel tetikleyici ve JSONB
- Seçilen: uyelik, rezervasyon ve paket_ucreti için tek tgf_denetim_izi fonksiyonu; zaman clock_timestamp(), kullanıcı session_user
- Gerekçe: Para ve hak doğuran üç tablo bunlardır. JSONB sayesinde sütun eklenince tetikleyici değişmez. Kayıt, işlemle aynı transaction'dadır: işlem geri alınırsa izi de kalmaz.
- Bedeli: Her yazma ikinci bir yazma getirir. Uygulama tek veri tabanı kullanıcısıyla bağlanırsa gerçek kişi görünmez. Tablo sahibi denetim kaydını silebilir.
- Yazan: Yusuf Veisoğlu

## KG-16 · 2026-12-29 · Aylık doluluğun somutlaştırılması ve yenilenmesi
- Seçenekler: Normal görünüm; tetikleyiciyle güncellenen özet tablo; somutlaştırılmış görünüm
- Seçilen: mv_sube_aylik_doluluk, gecelik REFRESH MATERIALIZED VIEW CONCURRENTLY
- Gerekçe: Rapor bitmiş oturumlara bakar, gün içinde değişmesi gerekmez. CONCURRENTLY yenileme sırasında okuyanları bekletmez.
- Bedeli: Veri en çok bir gün eskidir; benzersiz indeks ve dışarıdan bir zamanlayıcı gerekir.
- Yazan: Yusuf Veisoğlu

## KG-17 · 2026-12-29 · Kişinin en az bir alt tipte olması (İK-17)
- Seçenekler: Sağlamamak; kisi üzerinde tür sütunu; ertelenmiş kısıt tetikleyicisi
- Seçilen: DEFERRABLE INITIALLY DEFERRED kısıt tetikleyicisi
- Gerekçe: Kişi ve alt tipi iki ayrı komutla eklenir, ilk komuttan sonra kural geçici olarak bozuktur. Denetimin COMMIT'te yapılması buna izin verir.
- Bedeli: Hata, hatalı komutta değil COMMIT anında görünür.
- Yazan: Yusuf Veisoğlu

## KG-18 · 2026-12-29 · M5 olgu tablosunun tanesi
- Seçenekler: Oturum başına bir satır; günlük şube özeti; rezervasyon başına bir satır
- Seçilen: Rezervasyon başına bir satır, oturum_id dejenere boyut
- Gerekçe: Kohort raporu üye düzeyini, öncelik raporu tek rezervasyonu gerektirir. İnce taneden özete gidilir, özetten ayrıntıya dönülemez.
- Bedeli: kontenjan her satırda yinelenir ve doğrudan toplanamaz; önce oturuma göre gruplamak gerekir.
- Yazan: Yusuf Veisoğlu

## KG-19 · 2026-12-29 · Yıldız şemanın yüklenmesi
- Seçenekler: Her gece silip yeniden yüklemek; tetikleyiciyle anlık yüklemek; MERGE ile farkları yazmak
- Seçilen: analitik.artimli_yukle() içinde MERGE; boyutlarda tip 1 (üzerine yazma)
- Gerekçe: MERGE yeni, değişen ve silinen satırı tek komutta işler ve iki kez çalışınca satır çoğaltmaz. Tetikleyici her rezervasyonu yavaşlatırdı.
- Bedeli: Her çalıştırma kaynağın tamamını okur; panel en çok bir gün eskidir; boyutta değişen adın eski hâli kalmaz.
- Yazan: Yusuf Veisoğlu
