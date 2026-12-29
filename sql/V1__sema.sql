-- V1: tablolar, veri tipleri, NOT NULL ve birincil anahtarlar
CREATE EXTENSION IF NOT EXISTS btree_gist;

-- Yerel gün ve saat kuralları için veri tabanının varsayılan saat dilimi
DO $$
BEGIN
  EXECUTE format('ALTER DATABASE %I SET timezone TO %L', current_database(), 'Europe/Istanbul');
END $$;

CREATE TABLE sube (
  sube_id       integer GENERATED ALWAYS AS IDENTITY,
  ad            text NOT NULL,
  il            text NOT NULL,
  acilis_tarihi date NOT NULL,
  CONSTRAINT pk_sube PRIMARY KEY (sube_id)
);

-- Zayıf varlık: kısmi anahtar salon_no
CREATE TABLE salon (
  sube_id  integer  NOT NULL,
  salon_no smallint NOT NULL,
  ad       text     NOT NULL,
  kapasite smallint NOT NULL,
  CONSTRAINT pk_salon PRIMARY KEY (sube_id, salon_no)
);

-- Üst tip
CREATE TABLE kisi (
  kisi_id      integer GENERATED ALWAYS AS IDENTITY,
  ad           text NOT NULL,
  soyad        text NOT NULL,
  eposta       text,
  dogum_tarihi date,
  CONSTRAINT pk_kisi PRIMARY KEY (kisi_id)
);

-- Çok değerli nitelik
CREATE TABLE kisi_telefon (
  kisi_id integer NOT NULL,
  telefon text    NOT NULL,
  CONSTRAINT pk_kisi_telefon PRIMARY KEY (kisi_id, telefon)
);

-- Alt tipler (örtüşen, tam): anahtar üst tipten gelir
CREATE TABLE uye (
  uye_id               integer NOT NULL,
  kayit_tarihi         date    NOT NULL,
  tavsiye_eden_uye_id  integer,
  CONSTRAINT pk_uye PRIMARY KEY (uye_id)
);

CREATE TABLE egitmen (
  egitmen_id         integer NOT NULL,
  ise_baslama_tarihi date    NOT NULL,
  CONSTRAINT pk_egitmen PRIMARY KEY (egitmen_id)
);

CREATE TABLE uyelik_paketi (
  paket_id integer GENERATED ALWAYS AS IDENTITY,
  ad       text     NOT NULL,
  kapsam   text     NOT NULL,
  sure_ay  smallint NOT NULL,
  aktif    boolean  NOT NULL DEFAULT true,
  CONSTRAINT pk_uyelik_paketi PRIMARY KEY (paket_id)
);

-- Zayıf varlık (V2 ücret geçmişi): bitis_tarihi NULL ise ücret hâlâ geçerlidir
CREATE TABLE paket_ucreti (
  paket_id         integer       NOT NULL,
  baslangic_tarihi date          NOT NULL,
  bitis_tarihi     date,
  ucret            numeric(10,2) NOT NULL,
  CONSTRAINT pk_paket_ucreti PRIMARY KEY (paket_id, baslangic_tarihi)
);

-- sube_id: üyeliğin satıldığı ana şube; tek şubeli pakette kapsamı da belirler
CREATE TABLE uyelik (
  uyelik_id        integer GENERATED ALWAYS AS IDENTITY,
  uye_id           integer NOT NULL,
  paket_id         integer NOT NULL,
  sube_id          integer NOT NULL,
  satis_tarihi     date    NOT NULL,
  baslangic_tarihi date    NOT NULL,
  bitis_tarihi     date    NOT NULL,
  CONSTRAINT pk_uyelik PRIMARY KEY (uyelik_id)
);

-- Zayıf varlık: kısmi anahtar sira_no; iki uç gün de dahildir
CREATE TABLE uyelik_dondurma (
  uyelik_id        integer  NOT NULL,
  sira_no          smallint NOT NULL,
  baslangic_tarihi date     NOT NULL,
  bitis_tarihi     date     NOT NULL,
  CONSTRAINT pk_uyelik_dondurma PRIMARY KEY (uyelik_id, sira_no)
);

CREATE TABLE brans (
  brans_id integer GENERATED ALWAYS AS IDENTITY,
  ad       text NOT NULL,
  aciklama text,
  CONSTRAINT pk_brans PRIMARY KEY (brans_id)
);

-- M:N ilişki
CREATE TABLE egitmen_brans (
  egitmen_id   integer NOT NULL,
  brans_id     integer NOT NULL,
  yetki_tarihi date    NOT NULL,
  CONSTRAINT pk_egitmen_brans PRIMARY KEY (egitmen_id, brans_id)
);

CREATE TABLE grup_dersi (
  ders_id  integer GENERATED ALWAYS AS IDENTITY,
  brans_id integer NOT NULL,
  ad       text    NOT NULL,
  seviye   text    NOT NULL,
  CONSTRAINT pk_grup_dersi PRIMARY KEY (ders_id)
);

-- brans_id bilinçli denormalizasyondur: eğitmen yetkisi bileşik FK ile denetlenir
CREATE TABLE ders_oturumu (
  oturum_id  integer GENERATED ALWAYS AS IDENTITY,
  ders_id    integer     NOT NULL,
  brans_id   integer     NOT NULL,
  egitmen_id integer     NOT NULL,
  sube_id    integer     NOT NULL,
  salon_no   smallint    NOT NULL,
  baslangic  timestamptz NOT NULL,
  bitis      timestamptz NOT NULL,
  kontenjan  smallint    NOT NULL,
  CONSTRAINT pk_ders_oturumu PRIMARY KEY (oturum_id)
);

-- M:N ilişki (nitelikli). İptal satırında sira_no doluysa üye bekleme listesinden çıkmıştır.
CREATE TABLE rezervasyon (
  uye_id       integer     NOT NULL,
  oturum_id    integer     NOT NULL,
  durum        text        NOT NULL DEFAULT 'kayitli',
  sira_no      smallint,
  talep_zamani timestamptz NOT NULL DEFAULT now(),
  iptal_zamani timestamptz,
  CONSTRAINT pk_rezervasyon PRIMARY KEY (uye_id, oturum_id)
);

CREATE TABLE turnike_girisi (
  giris_id     bigint GENERATED ALWAYS AS IDENTITY,
  uye_id       integer     NOT NULL,
  sube_id      integer     NOT NULL,
  giris_zamani timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT pk_turnike_girisi PRIMARY KEY (giris_id)
);

-- V4 denetim izi: teknik tablo, ER diyagramında yer almaz
CREATE TABLE denetim_izi (
  denetim_id   bigint GENERATED ALWAYS AS IDENTITY,
  tablo_adi    text        NOT NULL,
  islem        text        NOT NULL,
  eski_deger   jsonb,
  yeni_deger   jsonb,
  kullanici    text        NOT NULL DEFAULT session_user,
  islem_zamani timestamptz NOT NULL DEFAULT clock_timestamp(),
  CONSTRAINT pk_denetim_izi PRIMARY KEY (denetim_id)
);
