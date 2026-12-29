# Ç7 · Sorgu sonuçları

Bu dosyayı `sorgular/sonuc_uret.sh` üretir, elle düzenlenmez. Her sorgunun ilk 10 satırı gösterilir.

## Q01 · Aralık 2026'da Pilates branşında hangi oturumlar, hangi şubede, hangi eğitmenle yapıldı?

- ER yolu: BRANŞ – branşındadır – GRUP DERSİ – dersindendir – DERS OTURUMU – verir – EĞİTMEN (KİŞİ); DERS OTURUMU – salonda yapılır – SALON – şubede bulunur – ŞUBE
- Kapsama: 4+ tablolu birleştirme (1/3)
- Sorgu: `sorgular/Q01_pilates_oturumlari.sql` · toplam 25 satır

```
 oturum_id |    baslangic     |       ders        |    sube     |   egitmen    
-----------+------------------+-------------------+-------------+--------------
      1721 | 2026-12-02 20:00 | Pilates Orta      | Meydan      | Elif Kılıç
      1726 | 2026-12-03 18:00 | Pilates Orta      | Beşirli     | Mehmet Çelik
      1729 | 2026-12-04 09:00 | Pilates Başlangıç | Of          | Elif Kılıç
      1746 | 2026-12-07 20:00 | Pilates Orta      | Merkez Rize | Tolga Uçar
      1760 | 2026-12-10 09:00 | Pilates Başlangıç | Kadıköy     | Tolga Uçar
      1762 | 2026-12-10 18:00 | Pilates Orta      | Akçaabat    | Mehmet Çelik
      1764 | 2026-12-10 20:00 | Pilates Orta      | Beşirli     | Mehmet Çelik
      1768 | 2026-12-11 18:00 | Pilates Orta      | Kadıköy     | Mehmet Çelik
      1770 | 2026-12-11 20:00 | Pilates Başlangıç | Beşirli     | Tolga Uçar
      1773 | 2026-12-12 18:00 | Pilates Başlangıç | Beşiktaş    | Elif Kılıç
```

## Q02 · 2026'da her şubenin üyelik geliri, satış günündeki ücretlerle ne kadardır?

- ER yolu: ŞUBE – şubesine bağlıdır – ÜYELİK – pakettendir – ÜYELİK PAKETİ – ücretlenir – PAKET ÜCRETİ
- Kapsama: 3 tablolu birleştirme (2/3), zamana bağlı birleştirme (İK-06)
- Sorgu: `sorgular/Q02_sube_geliri.sql` · toplam 18 satır

```
 sube_id |      sube      | satis |   gelir    
---------+----------------+-------+------------
       1 | Meydan         |   204 | 1488560.00
       2 | Beşirli        |    78 |  607910.00
       3 | Yomra          |    69 |  550110.00
       6 | Atakum         |    59 |  374870.00
       5 | Of             |    42 |  303840.00
       4 | Akçaabat       |    40 |  302210.00
       8 | Altınordu      |    43 |  294390.00
       9 | Ünye           |    36 |  267540.00
      10 | Merkez Giresun |    31 |  247000.00
      11 | Bulancak       |    44 |  226240.00
```

## Q03 · Kasım 2026'da kim, hangi şubedeki hangi derse kayıtlı olduğu hâlde gelmedi?

- ER yolu: KİŞİ (ÜYE) – rezervasyon yapar – DERS OTURUMU – dersindendir – GRUP DERSİ; DERS OTURUMU – salonda yapılır – SALON – şubede bulunur – ŞUBE
- Kapsama: 5 tablolu birleştirme (3/3)
- Sorgu: `sorgular/Q03_devamsizliklar.sql` · toplam 67 satır

```
    gun     | uye_id |      uye      |              ders               |      sube      
------------+--------+---------------+---------------------------------+----------------
 2026-11-02 |    169 | Ali Arslan    | Barre Başlangıç                 | İlkadım
 2026-11-02 |    535 | Kaan Yıldız   | Pilates Orta                    | Beşirli
 2026-11-02 |    275 | Emre Toprak   | Boks Başlangıç                  | Bornova
 2026-11-02 |    435 | Ali Sarı      | Boks Başlangıç                  | Bornova
 2026-11-04 |    305 | Esra Şahin    | CrossFit Orta                   | Beşirli
 2026-11-04 |    378 | Merve Polat   | CrossFit Orta                   | Beşirli
 2026-11-04 |    452 | Selin Işık    | Yoga İleri                      | Bornova
 2026-11-05 |    204 | Ahmet Kılıç   | Kickboks Orta                   | Meydan
 2026-11-05 |    520 | Tolga Öztürk  | Pilates Başlangıç               | Kadıköy
 2026-11-06 |     65 | Mehmet Bulut  | Step Aerobik Orta               | Meydan
```

## Q04 · Hiç girişi olmayanlar da dahil, her şubeye Aralık 2026'da kaç kez girildi?

- ER yolu: ŞUBE – şubede olur – TURNİKE GİRİŞİ
- Kapsama: Dış birleştirme (1/2)
- Sorgu: `sorgular/Q04_sube_giris_sayisi.sql` · toplam 20 satır

```
 sube_id |      sube      | giris 
---------+----------------+-------
      19 | Sürmene        |     0
      20 | Araklı         |     0
       9 | Ünye           |    29
      18 | Nilüfer        |    34
      15 | Beşiktaş       |    38
      16 | Çankaya        |    38
      17 | Bornova        |    48
      13 | Çayeli         |    49
      10 | Merkez Giresun |    51
      11 | Bulancak       |    51
```

## Q05 · 28 Aralık 2026'da geçerli üyeliği olduğu hâlde hiç rezervasyon yapmamış üyeler kimler?

- ER yolu: KİŞİ (ÜYE) – sahiptir – ÜYELİK; ÜYE – rezervasyon yapar – DERS OTURUMU (yok)
- Kapsama: Anti-join, NOT EXISTS (2/2)
- Sorgu: `sorgular/Q05_rezervasyonsuz_uyeler.sql` · toplam 32 satır

```
 uye_id |      uye      | bitis_tarihi 
--------+---------------+--------------
     87 | Elif Tekin    | 2027-03-15
    127 | Serkan Yılmaz | 2027-02-04
    167 | Emre Aksoy    | 2027-04-27
    247 | İrem Koç      | 2027-02-14
    287 | Ali Doğan     | 2027-03-14
    327 | Selin Koç     | 2027-01-26
    344 | Nehir Işık    | 2027-08-27
    360 | Leyla Yılmaz  | 2027-01-01
    389 | Özge Çelik    | 2027-06-11
    400 | Yiğit Polat   | 2027-07-25
```

## Q06 · Hangi derslerde oturumların en az yüzde 40'ında bekleme listesi oluştu?

- ER yolu: GRUP DERSİ – dersindendir – DERS OTURUMU – rezervasyon yapar – ÜYE
- Kapsama: GROUP BY + HAVING (1/2)
- Sorgu: `sorgular/Q06_yogun_dersler.sql` · toplam 15 satır

```
              ders               | oturum | listeli_oturum | yuzde 
---------------------------------+--------+----------------+-------
 Barre Başlangıç                 |     42 |             20 |  47.6
 Fonksiyonel Antrenman Başlangıç |     39 |             18 |  46.2
 Step Aerobik Orta               |     50 |             23 |  46.0
 HIIT Orta                       |     51 |             23 |  45.1
 TRX Orta                        |     61 |             27 |  44.3
 Pilates Başlangıç               |    143 |             63 |  44.1
 CrossFit Başlangıç              |     68 |             30 |  44.1
 Karın Kalça Başlangıç           |     47 |             20 |  42.6
 Pilates Orta                    |    102 |             43 |  42.2
 Yoga Orta                       |     87 |             36 |  41.4
```

## Q07 · Denetim izine göre hangi tablonun hangi alanı en az iki kez değiştirildi?

- ER yolu: Denetim izi (İK-07 teknik tablosu; ER modelinde ilişkisi yoktur)
- Kapsama: JSON sorgusu, GROUP BY + HAVING (2/2)
- Sorgu: `sorgular/Q07_denetim_degisen_alanlar.sql` · toplam 4 satır

```
  tablo_adi   |     alan     | degisim | ornek_eski |        ornek_yeni         
--------------+--------------+---------+------------+---------------------------
 paket_ucreti | bitis_tarihi |       8 | (null)     | 2027-01-31
 rezervasyon  | durum        |       4 | beklemede  | iptal
 rezervasyon  | iptal_zamani |       2 | (null)     | 2026-12-28T20:30:00+03:00
 rezervasyon  | sira_no      |       2 | 2          | (null)
```

## Q08 · Aylık ücreti, aynı kapsamdaki paketlerin ortalamasından yüksek olan paketler hangileri (28 Aralık 2026)?

- ER yolu: ÜYELİK PAKETİ – ücretlenir – PAKET ÜCRETİ
- Kapsama: İlişkili alt sorgu
- Sorgu: `sorgular/Q08_pahali_paketler.sql` · toplam 9 satır

```
           paket           |   kapsam    | aylik_ucret 
---------------------------+-------------+-------------
 Standart Tek Şube 1 Ay    | tek_sube    |     1710.00
 Standart Tek Şube 3 Ay    | tek_sube    |     1636.67
 Standart Tek Şube 6 Ay    | tek_sube    |     1531.67
 Standart Tek Şube 12 Ay   | tek_sube    |     1322.50
 Öğrenci Tek Şube 1 Ay     | tek_sube    |     1280.00
 Öğrenci Tek Şube 3 Ay     | tek_sube    |     1226.67
 Standart Tüm Şubeler 1 Ay | tum_subeler |     2560.00
 Standart Tüm Şubeler 3 Ay | tum_subeler |     2453.33
 Standart Tüm Şubeler 6 Ay | tum_subeler |     2296.67
```

## Q09 · Ekim 2026'da derse katılıp Kasım 2026'da hiçbir derse katılmayan üyeler kimler?

- ER yolu: KİŞİ (ÜYE) – rezervasyon yapar – DERS OTURUMU
- Kapsama: Küme işlemi (EXCEPT)
- Sorgu: `sorgular/Q09_derslerden_uzaklasanlar.sql` · toplam 55 satır

```
 uye_id |      uye       |        eposta         
--------+----------------+-----------------------
      1 | Ayşe Çetin     | kisi1@ornek.example
     15 | Aslı Aksoy     | kisi15@ornek.example
     74 | Fatma Polat    | kisi74@ornek.example
     91 | Ali Güler      | kisi91@ornek.example
     96 | Zeynep Koç     | kisi96@ornek.example
    107 | Zeynep Koç     | kisi107@ornek.example
    108 | Serkan Keskin  | kisi108@ornek.example
    112 | Derya Aydın    | kisi112@ornek.example
    122 | Mehmet Şen     | kisi122@ornek.example
    123 | Onur Polat     | kisi123@ornek.example
```

## Q10 · Pilates branşındaki derslerin hepsine en az bir kez katılmış üyeler kimler?

- ER yolu: KİŞİ (ÜYE) – rezervasyon yapar – DERS OTURUMU – dersindendir – GRUP DERSİ – branşındadır – BRANŞ
- Kapsama: Bölme (çift NOT EXISTS)
- Sorgu: `sorgular/Q10_tum_pilates_dersleri.sql` · toplam 144 satır

```
 uye_id |      uye      
--------+---------------
      1 | Ayşe Çetin
      4 | Ahmet Erdem
      5 | Hakan Yılmaz
      8 | Burcu Kaya
     10 | Ali Kaya
     17 | Nehir Kılıç
     20 | Mehmet Erdem
     21 | Serkan Yalçın
     26 | Merve Öztürk
     35 | Emre Uçar
```

## Q11 · 1 numaralı üyenin doğrudan ve dolaylı olarak getirdiği üyeler kimler, kaçıncı düzeydeler?

- ER yolu: ÜYE – tavsiye eder – ÜYE (öz-ilişki)
- Kapsama: WITH RECURSIVE
- Sorgu: `sorgular/Q11_tavsiye_agaci.sql` · toplam 74 satır

```
 duzey | uye_id |      uye      |                  zincir                  
-------+--------+---------------+------------------------------------------
     1 |      2 | Ayşe Akın     | 1 > 2
     2 |      3 | Can Kurt      | 1 > 2 > 3
     3 |      4 | Ahmet Erdem   | 1 > 2 > 3 > 4
     4 |      5 | Hakan Yılmaz  | 1 > 2 > 3 > 4 > 5
     5 |      6 | Can Şahin     | 1 > 2 > 3 > 4 > 5 > 6
     6 |    414 | Deniz Güneş   | 1 > 2 > 3 > 4 > 5 > 6 > 414
     6 |    437 | Emre Akın     | 1 > 2 > 3 > 4 > 5 > 6 > 437
     6 |    460 | Çağla Akın    | 1 > 2 > 3 > 4 > 5 > 6 > 460
     4 |     39 | Kerem Bulut   | 1 > 2 > 3 > 4 > 39
     5 |     42 | Burcu Yalçın  | 1 > 2 > 3 > 4 > 39 > 42
```

## Q12 · Her şubede 2026 boyunca en çok derse katılan ilk 3 üye kimdir?

- ER yolu: KİŞİ (ÜYE) – rezervasyon yapar – DERS OTURUMU – salonda yapılır – SALON – şubede bulunur – ŞUBE
- Kapsama: Pencere fonksiyonu: sıralama (1/3)
- Sorgu: `sorgular/Q12_sube_en_aktif_uyeler.sql` · toplam 54 satır

```
      sube      | sira |      uye      | katilim 
----------------+------+---------------+---------
 Meydan         |    1 | Umut Güler    |      20
 Meydan         |    2 | Mehmet Arslan |      20
 Meydan         |    3 | Nehir Aydın   |      20
 Beşirli        |    1 | Serkan Uçar   |      17
 Beşirli        |    2 | Ceren Şen     |      17
 Beşirli        |    3 | Ali Kaya      |      16
 Yomra          |    1 | Nehir Aydın   |      12
 Yomra          |    2 | Deniz Sarı    |      11
 Yomra          |    3 | Esra Demir    |       9
 Akçaabat       |    1 | Serkan Akın   |       8
```

## Q13 · 2026'da aylık ders katılımı bir önceki aya göre yüzde kaç değişti?

- ER yolu: ÜYE – rezervasyon yapar – DERS OTURUMU
- Kapsama: Pencere fonksiyonu: LAG (2/3)
- Sorgu: `sorgular/Q13_aylik_katilim_degisimi.sql` · toplam 12 satır

```
   ay    | katilim | onceki_ay | degisim_yuzdesi 
---------+---------+-----------+-----------------
 2026-01 |     797 |    (null) |          (null)
 2026-02 |     773 |       797 |            -3.0
 2026-03 |     809 |       773 |             4.7
 2026-04 |     831 |       809 |             2.7
 2026-05 |     814 |       831 |            -2.0
 2026-06 |     802 |       814 |            -1.5
 2026-07 |     881 |       802 |             9.9
 2026-08 |     837 |       881 |            -5.0
 2026-09 |     830 |       837 |            -0.8
 2026-10 |     863 |       830 |             4.0
```

## Q14 · 2026 üyelik geliri ay ay nasıl birikti?

- ER yolu: ÜYELİK – pakettendir – ÜYELİK PAKETİ – ücretlenir – PAKET ÜCRETİ
- Kapsama: Pencere fonksiyonu: birikimli toplam (3/3)
- Sorgu: `sorgular/Q14_birikimli_gelir.sql` · toplam 12 satır

```
   ay    |   gelir   | birikimli_gelir 
---------+-----------+-----------------
 2026-01 | 433300.00 |       433300.00
 2026-02 | 335510.00 |       768810.00
 2026-03 | 455630.00 |      1224440.00
 2026-04 | 397320.00 |      1621760.00
 2026-05 | 432050.00 |      2053810.00
 2026-06 | 416450.00 |      2470260.00
 2026-07 | 635900.00 |      3106160.00
 2026-08 | 523290.00 |      3629450.00
 2026-09 | 706010.00 |      4335460.00
 2026-10 | 689890.00 |      5025350.00
```

## Q15 · Yeni sezon kataloğu işlenince hangi paketler güncellenir, hangileri eklenir?

- ER yolu: ÜYELİK PAKETİ
- Kapsama: MERGE
- Sorgu: `sorgular/Q15_paket_katalogu_merge.sql` · toplam 3 satır

```
 islem  |         paket          | aktif 
--------+------------------------+-------
 UPDATE | Gündüz Tek Şube 12 Ay  | t
 INSERT | Yaz Tek Şube 2 Ay      | t
 INSERT | Aile Tüm Şubeler 12 Ay | t
```
