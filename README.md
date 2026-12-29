# Spor salonu ve grup dersleri veri tabanı

YZG3003 Veritabanı Yönetim Sistemleri dönem projesi, Güz 2026–2027

| | |
|---|---|
| Ekip | Yusuf Veisoğlu (tek kişi) · ekip no: atanmadı |
| Senaryo | S9 · Spor salonu ve grup dersleri |
| VTYS | PostgreSQL 19.0, `btree_gist` uzantısı (PostgreSQL ile gelir, `kur.sql` kurar) |
| Modül | M5 · Analitik ve raporlama |
| Varyasyon kuralları | V2 (ücret geçmişi) ve V4 (denetim izi) |

Varyasyon kuralları hakkında: Bu iki kuralı ders sorumlusu atamadı, atama gelmediği için geçici olarak ben seçtim (KG-01).

## Kurulum

Boş ve **UTF8** kodlamalı bir veri tabanı gerekir. Komutlar depo kökünden çalıştırılır; `kur.sql` başka dizinden de çalışır.

```
createdb -h localhost -U postgres -E UTF8 -T template0 spor_salonu
psql -h localhost -U postgres -d spor_salonu -v ON_ERROR_STOP=1 -f kur.sql
```

Son satırda `Kurulum tamamlandi.` yazar. `kur.sql` ilk hatada durur. Yeniden kurmak için önce `dropdb -h localhost -U postgres spor_salonu`.

## Testler, sorgular ve raporlar

```
psql -h localhost -U postgres -d spor_salonu -P pager=off -f tests/kural_testleri.sql
psql -h localhost -U postgres -d spor_salonu -P pager=off -f tests/veri_denetimi.sql
psql -h localhost -U postgres -d spor_salonu -P pager=off -f sorgular/tumu.sql
psql -h localhost -U postgres -d spor_salonu -P pager=off -f modul/artimli_yukleme_testi.sql
psql -h localhost -U postgres -d spor_salonu -P pager=off -f modul/tumu.sql
```

| Dosya | Beklenen sonuç |
|---|---|
| tests/kural_testleri.sql | 68 test, sonda `Tüm kural testleri geçti`; veriyi değiştirmez |
| tests/veri_denetimi.sql | 12 satırda `ihlal = 0`, sonda `Veri denetimi geçti` |
| modul/artimli_yukleme_testi.sql | M-1 – M-4 geçti; veriyi değiştirmez |

Panel yenileme (gecelik iş): `CALL analitik.panel_yenile();`

**Windows'ta Türkçe harfler:** PowerShell penceresinde harfler bozuk ya da eksik görünebilir. Bu yalnız ekran görüntüsüdür, veri tabanındaki kayıtlar doğrudur. `chcp 65001` çoğu durumda düzeltir. Düzelmezse çıktıyı dosyaya yazdırıp VS Code'da açın: `psql ... -f sorgular/tumu.sql -o cikti.txt`.

## Depo düzeni

| Yol | İçerik |
|---|---|
| kur.sql | V1 – V6 dosyalarını sırayla çağırır |
| sql/ | V1 şema, V2 kısıtlar, V3 veri, V4 görünümler, V5 fonksiyon ve tetikleyiciler, V6 yıldız şema |
| sorgular/ | Q01 – Q15; `sonuc_uret.sh` sonuç dosyasını üretir |
| tests/ | Kural testleri ve veri denetimi |
| modul/ | M5 raporları R1 – R8, artımlı yükleme testi, ara not, modül raporu |
| docs/ | rapor.pdf, ER diyagramı ve kaynağı, iş kuralları, izlenebilirlik, karar günlüğü, normalizasyon, YZ beyanı |

## Katkı tablosu

| Üye | Bileşenler |
|---|---|
| Yusuf Veisoğlu | Ç1 – Ç9, M5 ve belgeleme (yapay zekâ desteğiyle; kapsamı `docs/yz_beyani.md` dosyasında) |
