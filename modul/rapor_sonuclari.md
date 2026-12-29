# M5 · Rapor sonuçları

Bu dosyayı `modul/sonuc_uret.sh` üretir, elle düzenlenmez. Her raporun ilk 10 satırı gösterilir.

## R1 · 2026'nın son çeyreğinde katılım il, şube ve ay kırılımında, ara toplamlarla nasıl dağıldı?

- Teknik: ROLLUP (1/2)
- Dosya: `modul/R1_il_sube_ay_katilim.sql` · toplam 81 satır

```
      il      |      sube      |   ay    | katilim | gelmeme 
--------------+----------------+---------+---------+---------
 Genel toplam | (tümü)         | (tümü)  |    2413 |     202
 Ankara       | (tümü)         | (tümü)  |      57 |       2
 Ankara       | Çankaya        | (tümü)  |      57 |       2
 Ankara       | Çankaya        | 2026-10 |      15 |       2
 Ankara       | Çankaya        | 2026-11 |      24 |       0
 Ankara       | Çankaya        | 2026-12 |      18 |       0
 Bursa        | (tümü)         | (tümü)  |      68 |       5
 Bursa        | Nilüfer        | (tümü)  |      68 |       5
 Bursa        | Nilüfer        | 2026-10 |      42 |       3
 Bursa        | Nilüfer        | 2026-11 |      13 |       1
```

## R2 · Katılım branşa göre, haftanın gününe göre ve ikisi birlikte nasıl dağılıyor?

- Teknik: GROUPING SETS (2/2)
- Dosya: `modul/R2_brans_gun_katilim.sql` · toplam 140 satır

```
    duzey     |         brans         |    gun    | katilim 
--------------+-----------------------+-----------+---------
 genel        | (tümü)                | (tümü)    |    9787
 gün          | (tümü)                | Pazartesi |    1613
 gün          | (tümü)                | Salı      |    1603
 gün          | (tümü)                | Çarşamba  |    1636
 gün          | (tümü)                | Perşembe  |    1636
 gün          | (tümü)                | Cuma      |    1630
 gün          | (tümü)                | Cumartesi |    1669
 branş        | Pilates               | (tümü)    |    1789
 branş        | Yoga                  | (tümü)    |    1287
 branş        | Spinning              | (tümü)    |    1074
```

## R3 · Aralık 2026'da günlük katılımın son 7 günlük ortalaması nasıl seyretti?

- Teknik: Hareketli ortalama
- Dosya: `modul/R3_yedi_gunluk_ortalama.sql` · toplam 27 satır

```
   tarih    |  gun_adi  | katilim | ortalama_7_gun 
------------+-----------+---------+----------------
 2026-12-01 | Salı      |      29 |           25.0
 2026-12-02 | Çarşamba  |      36 |           25.4
 2026-12-03 | Perşembe  |      34 |           26.3
 2026-12-04 | Cuma      |      27 |           26.0
 2026-12-05 | Cumartesi |      33 |           26.6
 2026-12-06 | Pazar     |       0 |           26.6
 2026-12-07 | Pazartesi |      26 |           26.4
 2026-12-08 | Salı      |      29 |           26.4
 2026-12-09 | Çarşamba  |      31 |           25.7
 2026-12-10 | Perşembe  |      36 |           26.0
```

## R4 · Üyeler branşlara göre rezervasyonu kaç saat önce yapıyor (medyan ve %90)?

- Teknik: Yüzdelik (percentile_cont)
- Dosya: `modul/R4_rezervasyon_onceligi.sql` · toplam 19 satır

```
         brans         | rezervasyon | medyan_saat | yuzde90_saat 
-----------------------+-------------+-------------+--------------
 Kürek                 |         271 |       102.9 |        283.4
 Aikido                |         312 |        91.5 |        260.7
 Halter                |         169 |        89.4 |        270.1
 Fonksiyonel Antrenman |         350 |        89.0 |        268.8
 Meditasyon            |         411 |        85.3 |        257.9
 HIIT                  |         705 |        83.3 |        268.0
 Pilates               |        2959 |        82.5 |        263.9
 Boks                  |         965 |        81.7 |        268.8
 Spinning              |        1725 |        81.5 |        274.5
 Barre                 |         381 |        81.0 |        261.2
```

## R5 · Kayıt ayına göre üyelerin yüzde kaçı sonraki aylarda derse katılmayı sürdürüyor?

- Teknik: Kohort (tutma) analizi
- Dosya: `modul/R5_kohort_devam.sql` · toplam 12 satır

```
 kayit_ayi | uye | a0 |   a1   |   a2   |   a3   |   a4   |   a5   |   a6   
-----------+-----+----+--------+--------+--------+--------+--------+--------
 2026-01   |  35 | 51 |     63 |     71 |     71 |     57 |     54 |     46
 2026-02   |  31 | 39 |     68 |     58 |     58 |     48 |     52 |     52
 2026-03   |  35 | 34 |     49 |     57 |     60 |     60 |     49 |     66
 2026-04   |  33 | 24 |     64 |     52 |     58 |     58 |     52 |     48
 2026-05   |  35 | 43 |     60 |     51 |     60 |     46 |     40 |     34
 2026-06   |  34 | 29 |     50 |     38 |     53 |     50 |     41 |     38
 2026-07   |  35 | 37 |     60 |     63 |     63 |     57 |     69 | (null)
 2026-08   |  34 | 38 |     53 |     44 |     38 |     32 | (null) | (null)
 2026-09   |  34 | 26 |     68 |     68 |     71 | (null) | (null) | (null)
 2026-10   |  35 | 29 |     60 |     63 | (null) | (null) | (null) | (null)
```

## R6 · Her çeyrekte katılım ve gelmeme oranı bir önceki çeyreğe göre nasıl değişti?

- Teknik: Dönem karşılaştırma (LAG)
- Dosya: `modul/R6_ceyrek_karsilastirma.sql` · toplam 4 satır

```
  donem  | katilim |  fark  | degisim_yuzdesi | gelmeme_yuzdesi | gelmeme_farki 
---------+---------+--------+-----------------+-----------------+---------------
 2026-Ç1 |    2379 | (null) |          (null) |             7.8 |        (null)
 2026-Ç2 |    2447 |     68 |             2.9 |             7.1 |          -0.7
 2026-Ç3 |    2548 |    101 |             4.1 |             7.3 |           0.2
 2026-Ç4 |    2413 |   -135 |            -5.3 |             7.7 |           0.4
```

## R7 · Her şubede en çok katılım alan ilk 3 ders hangileri?

- Teknik: Grup içi ilk N
- Dosya: `modul/R7_sube_ilk_uc_ders.sql` · toplam 60 satır

```
      sube      | sira |              ders               | katilim 
----------------+------+---------------------------------+---------
 Meydan         |    1 | Pilates Orta                    |     106
 Meydan         |    2 | Pilates İleri                   |      99
 Meydan         |    3 | Pilates Başlangıç               |      93
 Beşirli        |    1 | Pilates Orta                    |     108
 Beşirli        |    2 | Yoga Orta                       |     104
 Beşirli        |    3 | CrossFit Başlangıç              |      99
 Yomra          |    1 | Spinning Orta                   |      54
 Yomra          |    2 | Pilates İleri                   |      50
 Yomra          |    3 | Yoga İleri                      |      45
 Akçaabat       |    1 | Kickboks Orta                   |      39
```

## R8 · Aylık doluluk ne kadar, en dolu şube hangisi?

- Teknik: Panel (somutlaştırılmış görünüm)
- Dosya: `modul/R8_aylik_doluluk_paneli.sql` · toplam 12 satır

```
   ay    | oturum | kontenjan | katilan | doluluk_yuzdesi |     en_dolu_sube     
---------+--------+-----------+---------+-----------------+----------------------
 2026-01 |    156 |      1164 |     797 |            68.5 | Merkez Giresun (%88)
 2026-02 |    144 |      1095 |     773 |            70.6 | Akçaabat (%85)
 2026-03 |    156 |      1180 |     809 |            68.6 | Bornova (%84)
 2026-04 |    156 |      1179 |     831 |            70.5 | Bornova (%83)
 2026-05 |    156 |      1158 |     814 |            70.3 | Kadıköy (%92)
 2026-06 |    156 |      1184 |     802 |            67.7 | Bulancak (%94)
 2026-07 |    162 |      1243 |     881 |            70.9 | Merkez Rize (%93)
 2026-08 |    155 |      1173 |     837 |            71.4 | Beşiktaş (%92)
 2026-09 |    156 |      1163 |     830 |            71.4 | Altınordu (%93)
 2026-10 |    162 |      1231 |     863 |            70.1 | Of (%88)
```
