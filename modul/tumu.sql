-- Bütün raporları çalıştırır: psql -d spor_salonu -P pager=off -f modul/tumu.sql
\set ON_ERROR_STOP on
\encoding UTF8
SET timezone = 'Europe/Istanbul';
\echo '=== R1 ==='
\ir R1_il_sube_ay_katilim.sql
\echo '=== R2 ==='
\ir R2_brans_gun_katilim.sql
\echo '=== R3 ==='
\ir R3_yedi_gunluk_ortalama.sql
\echo '=== R4 ==='
\ir R4_rezervasyon_onceligi.sql
\echo '=== R5 ==='
\ir R5_kohort_devam.sql
\echo '=== R6 ==='
\ir R6_ceyrek_karsilastirma.sql
\echo '=== R7 ==='
\ir R7_sube_ilk_uc_ders.sql
\echo '=== R8 ==='
\ir R8_aylik_doluluk_paneli.sql
