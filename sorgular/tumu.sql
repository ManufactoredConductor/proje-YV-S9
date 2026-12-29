-- Bütün sorguları sırayla çalıştırır: psql -d spor_salonu -P pager=off -f sorgular/tumu.sql
\set ON_ERROR_STOP on
\encoding UTF8
SET timezone = 'Europe/Istanbul';
\echo '=== Q01 ==='
\ir Q01_pilates_oturumlari.sql
\echo '=== Q02 ==='
\ir Q02_sube_geliri.sql
\echo '=== Q03 ==='
\ir Q03_devamsizliklar.sql
\echo '=== Q04 ==='
\ir Q04_sube_giris_sayisi.sql
\echo '=== Q05 ==='
\ir Q05_rezervasyonsuz_uyeler.sql
\echo '=== Q06 ==='
\ir Q06_yogun_dersler.sql
\echo '=== Q07 ==='
\ir Q07_denetim_degisen_alanlar.sql
\echo '=== Q08 ==='
\ir Q08_pahali_paketler.sql
\echo '=== Q09 ==='
\ir Q09_derslerden_uzaklasanlar.sql
\echo '=== Q10 ==='
\ir Q10_tum_pilates_dersleri.sql
\echo '=== Q11 ==='
\ir Q11_tavsiye_agaci.sql
\echo '=== Q12 ==='
\ir Q12_sube_en_aktif_uyeler.sql
\echo '=== Q13 ==='
\ir Q13_aylik_katilim_degisimi.sql
\echo '=== Q14 ==='
\ir Q14_birikimli_gelir.sql
\echo '=== Q15 ==='
\ir Q15_paket_katalogu_merge.sql
