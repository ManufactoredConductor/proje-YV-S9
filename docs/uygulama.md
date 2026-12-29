# Ç5 · DDL ve kısıtlar

Tablolar `V1__sema.sql`, kısıtlar `V2__kisitlar.sql` dosyasındadır. İşlemsel şemada 17 tablo, 20 yabancı anahtar, 18 adlandırılmış CHECK, 5 UNIQUE kısıtı, 2 benzersiz indeks ve 5 EXCLUDE kısıtı bulunur.

| Gereksinim | Karşılığı |
|---|---|
| Otomatik artan anahtar | GENERATED ALWAYS AS IDENTITY (ör. uyelik.uyelik_id) |
| Bileşik PK | pk_rezervasyon (uye_id, oturum_id), pk_salon, pk_egitmen_brans |
| Bileşik FK | fk_ders_oturumu_yetki (egitmen_id, brans_id), fk_ders_oturumu_ders, fk_ders_oturumu_salon |
| Çok sütunlu CHECK | ck_ders_oturumu_sure, ck_uyelik_aralik, ck_rezervasyon_iptal, ck_rezervasyon_sira |
| Koşullu benzersizlik | uq_rezervasyon_bekleme: (oturum_id, sira_no) WHERE durum = 'beklemede' |
| Çakışma kuralı | ex_ders_oturumu_egitmen, ex_ders_oturumu_salon, ex_paket_ucreti_aralik, ex_uyelik_aralik, ex_uyelik_dondurma_aralik |
| Veri tipleri | Tutar numeric(10,2), an timestamptz, gün düzeyi date |
| FK eylemleri | Hepsi açıkça yazılıdır, gerekçeleri KG-07'dedir |

Çakışma kuralının ve bileşik yabancı anahtarın yazımı:

```sql
  ADD CONSTRAINT fk_ders_oturumu_yetki                                            -- İK-04
  FOREIGN KEY (egitmen_id, brans_id) REFERENCES egitmen_brans (egitmen_id, brans_id)
  ON DELETE RESTRICT ON UPDATE RESTRICT,

  ADD CONSTRAINT ex_ders_oturumu_egitmen                                          -- İK-04
  EXCLUDE USING gist (egitmen_id WITH =, tstzrange(baslangic, bitis) WITH &&),
  ADD CONSTRAINT ex_ders_oturumu_salon                                            -- İK-09
  EXCLUDE USING gist (sube_id WITH =, salon_no WITH =, tstzrange(baslangic, bitis) WITH &&);
```

# Ç6 · Veri

`V3__veri.sql` veriyi generate_series ve sabit setseed ile üretir; her kurulumda aynı veri oluşur. Rezervasyonlar; talep, iptal ve yoklama olaylarının zaman sırasıyla işlenmesiyle üretilir (KG-12). Kişiler sentetiktir, e-postalar ornek.example alan adındadır.

| Tablo | Satır | Tablo | Satır |
|---|--:|---|--:|
| turnike_girisi | 16041 | egitmen_brans | 60 |
| rezervasyon | 15669 | salon | 40 |
| ders_oturumu | 2028 | grup_dersi | 32 |
| uyelik | 1137 | egitmen | 30 |
| kisi_telefon | 666 | denetim_izi | 22 |
| kisi | 626 | brans | 20 |
| uye | 601 | sube | 20 |
| uyelik_dondurma | 269 | uyelik_paketi | 20 |
| paket_ucreti | 68 |  |  |

Sayılar V5'in sonundaki örnek işlemleri de içerir. Uç durumlar:

- NULL: 56 kişinin e-postası yoktur; doğum tarihi, branş açıklaması ve açık ücretin bitişi de boş olabilir.
- Hareketi olmayan kayıtlar: 19 ve 20 numaralı şubeler, 10 üyeliksiz üye, hiç satılmayan paket 20, dersi olmayan Capoeira branşı, yetkisi olmayan eğitmen 625.
- Sınır değerler: tam 30 günlük dondurmalar, 9 düzey derinliğe inen tavsiye zinciri, tam dolu oturumlar.
