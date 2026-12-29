# M5 · Analitik ve raporlama: ara not

Ekip: Yusuf Veisoğlu (ekip no: atanmadı) · 2026-12-29 · Durum: tasarım tamam, V6 henüz yazılmadı

## Amaç
İşlemsel şema tek tek kayıtları doğru tutar; yönetimin soruları ise binlerce rezervasyonu tarih, ders ve şubeye göre toplar. Modül, rezervasyon verisini bir yıldız şemaya taşıyıp raporları oradan üretecek.

## Yıldız şema
Olgunun tanesi: **bir üyenin bir oturuma yaptığı bir rezervasyon** (yaklaşık 15.700 satır).

| Tablo | İçerik |
|---|---|
| olgu_rezervasyon | Boyut anahtarları; katıldı, gelmedi, iptal, bekleme ölçüleri (0/1); rezervasyonun kaç saat önce yapıldığı |
| boyut_tarih | Gün, ay, çeyrek, yıl, haftanın günü, hafta sonu mu |
| boyut_uye | Kayıt ayı (kohort), yaş grubu, tavsiyeyle mi geldi |
| boyut_ders | Ders, seviye, branş |
| boyut_sube | Şube, il |

Boyutlarda ders ve branş aynı satırda durur. Bu denormalizasyon kabul edilir: tablo yalnız yükleme işlemiyle yazılır, raporlar daha az birleştirme yapar.

## Yükleme
- İlk yükleme: INSERT … SELECT.
- Artımlı yükleme: (uye_id, oturum_id) üzerinden MERGE. Yeni rezervasyon eklenir, durumu değişen güncellenir. Sınama: iki kez çalışınca satır sayısı değişmemeli.

## Raporlar
| No | Rapor | Teknik |
|---|---|---|
| R1 | İl, şube ve ay kırılımında katılım | ROLLUP |
| R2 | Branş ve haftanın günü, ayrı ayrı ve birlikte | GROUPING SETS |
| R3 | Günlük katılımın 7 günlük ortalaması | Hareketli ortalama |
| R4 | Rezervasyonun kaç saat önce yapıldığı: medyan ve %90 | percentile_cont |
| R5 | Kayıt ayına göre üyelerin sonraki aylarda devamı | Kohort |
| R6 | Çeyreklik katılımın öncekine göre değişimi | LAG |
| R7 | Her şubede en çok katılım alan 3 ders | Grup içi ilk N |
| R8 | Aylık doluluk paneli | Somutlaştırılmış görünüm |

Panel gecelik tam yenilemeyle güncellenecek; mv_sube_aylik_doluluk bunun ilk örneğidir.

## İlk deneme
2026'nın ikinci yarısında kapsama göre üyelik geliri, işlemsel şema üzerinde ROLLUP ile:

```
   ceyrek   |   kapsam    | satis |   gelir    
------------+-------------+-------+------------
 2026-07-01 | tek_sube    |   130 |  732090.00
 2026-07-01 | tum_subeler |   112 | 1133110.00
 2026-07-01 | (toplam)    |   242 | 1865200.00
 2026-10-01 | tek_sube    |   132 |  798070.00
 2026-10-01 | tum_subeler |   102 | 1061100.00
 2026-10-01 | (toplam)    |   234 | 1859170.00
 (toplam)   | (toplam)    |   476 | 3724370.00
```

Görülen sorun: ROLLUP'ın toplam satırındaki NULL, verideki gerçek NULL'dan ayırt edilemez. Raporlarda GROUPING() ile etiketlenecek.
