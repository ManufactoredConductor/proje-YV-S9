-- Temiz kurulum (boş ve UTF8 kodlamalı veri tabanında):
--   createdb -h localhost -U postgres -E UTF8 -T template0 spor_salonu
--   psql -h localhost -U postgres -d spor_salonu -v ON_ERROR_STOP=1 -f kur.sql
\set ON_ERROR_STOP on
\encoding UTF8
SET client_min_messages = warning;
SET timezone = 'Europe/Istanbul';
DO $$
BEGIN
  IF current_setting('server_encoding') <> 'UTF8' THEN
    RAISE EXCEPTION 'Veri tabani UTF8 olmali: createdb -E UTF8 -T template0 spor_salonu';
  END IF;
END $$;
\ir sql/V1__sema.sql
\ir sql/V2__kisitlar.sql
\ir sql/V3__veri.sql
\ir sql/V4__gorunumler.sql
\ir sql/V5__fonksiyon_tetikleyici.sql
\ir sql/V6__m5_yildiz_sema.sql
\echo 'Kurulum tamamlandi.'
