-- V2: UNIQUE, CHECK, FOREIGN KEY, EXCLUDE kısıtları ve indeksler
-- FK eylemlerinin gerekçesi: docs/karar_gunlugu.md, KG-07

-- Benzersizlik
ALTER TABLE sube          ADD CONSTRAINT uq_sube_ad UNIQUE (ad);
ALTER TABLE uyelik_paketi ADD CONSTRAINT uq_uyelik_paketi_ad UNIQUE (ad);
ALTER TABLE brans         ADD CONSTRAINT uq_brans_ad UNIQUE (ad);
ALTER TABLE grup_dersi    ADD CONSTRAINT uq_grup_dersi_ad UNIQUE (ad),
                          ADD CONSTRAINT uq_grup_dersi_ders_brans UNIQUE (ders_id, brans_id);
CREATE UNIQUE INDEX uq_kisi_eposta ON kisi (lower(eposta));                       -- İK-14
CREATE UNIQUE INDEX uq_rezervasyon_bekleme ON rezervasyon (oturum_id, sira_no)
  WHERE durum = 'beklemede';                                                      -- İK-12

-- CHECK
ALTER TABLE salon ADD CONSTRAINT ck_salon_no CHECK (salon_no > 0),
                  ADD CONSTRAINT ck_salon_kapasite CHECK (kapasite > 0);
ALTER TABLE kisi_telefon ADD CONSTRAINT ck_kisi_telefon_bicim CHECK (telefon ~ '^\+90[0-9]{10}$');
ALTER TABLE uye ADD CONSTRAINT ck_uye_kendini_tavsiye CHECK (tavsiye_eden_uye_id <> uye_id);  -- İK-13
ALTER TABLE uyelik_paketi
  ADD CONSTRAINT ck_uyelik_paketi_kapsam CHECK (kapsam IN ('tek_sube', 'tum_subeler')),
  ADD CONSTRAINT ck_uyelik_paketi_sure CHECK (sure_ay BETWEEN 1 AND 24);
ALTER TABLE paket_ucreti
  ADD CONSTRAINT ck_paket_ucreti_tutar CHECK (ucret > 0),
  ADD CONSTRAINT ck_paket_ucreti_aralik CHECK (bitis_tarihi >= baslangic_tarihi);
ALTER TABLE uyelik
  ADD CONSTRAINT ck_uyelik_aralik CHECK (bitis_tarihi > baslangic_tarihi),
  ADD CONSTRAINT ck_uyelik_satis CHECK (satis_tarihi <= baslangic_tarihi);
ALTER TABLE uyelik_dondurma
  ADD CONSTRAINT ck_uyelik_dondurma_aralik
      CHECK (bitis_tarihi >= baslangic_tarihi AND bitis_tarihi - baslangic_tarihi < 30);  -- İK-05
ALTER TABLE grup_dersi
  ADD CONSTRAINT ck_grup_dersi_seviye CHECK (seviye IN ('baslangic', 'orta', 'ileri'));
ALTER TABLE ders_oturumu
  ADD CONSTRAINT ck_ders_oturumu_sure                                             -- İK-10
      CHECK (bitis >= baslangic + interval '30 minutes' AND bitis <= baslangic + interval '3 hours'),
  ADD CONSTRAINT ck_ders_oturumu_kontenjan CHECK (kontenjan > 0);
ALTER TABLE rezervasyon
  ADD CONSTRAINT ck_rezervasyon_durum
      CHECK (durum IN ('kayitli', 'beklemede', 'iptal', 'katildi', 'gelmedi')),
  ADD CONSTRAINT ck_rezervasyon_sira                                              -- İK-12
      CHECK (CASE durum WHEN 'beklemede' THEN sira_no IS NOT NULL
                        WHEN 'iptal' THEN true
                        ELSE sira_no IS NULL END AND sira_no > 0),
  ADD CONSTRAINT ck_rezervasyon_iptal                                             -- İK-18
      CHECK ((durum = 'iptal') = (iptal_zamani IS NOT NULL) AND iptal_zamani >= talep_zamani);
ALTER TABLE denetim_izi
  ADD CONSTRAINT ck_denetim_izi_deger                                             -- İK-07
      CHECK (CASE islem WHEN 'INSERT' THEN eski_deger IS NULL AND yeni_deger IS NOT NULL
                        WHEN 'UPDATE' THEN eski_deger IS NOT NULL AND yeni_deger IS NOT NULL
                        WHEN 'DELETE' THEN eski_deger IS NOT NULL AND yeni_deger IS NULL
                        ELSE false END);

-- FOREIGN KEY
ALTER TABLE salon ADD CONSTRAINT fk_salon_sube
  FOREIGN KEY (sube_id) REFERENCES sube ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE kisi_telefon ADD CONSTRAINT fk_kisi_telefon_kisi
  FOREIGN KEY (kisi_id) REFERENCES kisi ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE uye
  ADD CONSTRAINT fk_uye_kisi
  FOREIGN KEY (uye_id) REFERENCES kisi ON DELETE CASCADE ON UPDATE RESTRICT,
  ADD CONSTRAINT fk_uye_tavsiye_eden
  FOREIGN KEY (tavsiye_eden_uye_id) REFERENCES uye ON DELETE SET NULL ON UPDATE RESTRICT;
ALTER TABLE egitmen ADD CONSTRAINT fk_egitmen_kisi
  FOREIGN KEY (egitmen_id) REFERENCES kisi ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE paket_ucreti ADD CONSTRAINT fk_paket_ucreti_paket
  FOREIGN KEY (paket_id) REFERENCES uyelik_paketi ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE uyelik
  ADD CONSTRAINT fk_uyelik_uye
  FOREIGN KEY (uye_id) REFERENCES uye ON DELETE RESTRICT ON UPDATE RESTRICT,
  ADD CONSTRAINT fk_uyelik_paket
  FOREIGN KEY (paket_id) REFERENCES uyelik_paketi ON DELETE RESTRICT ON UPDATE RESTRICT,
  ADD CONSTRAINT fk_uyelik_sube
  FOREIGN KEY (sube_id) REFERENCES sube ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE uyelik_dondurma ADD CONSTRAINT fk_uyelik_dondurma_uyelik
  FOREIGN KEY (uyelik_id) REFERENCES uyelik ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE egitmen_brans
  ADD CONSTRAINT fk_egitmen_brans_egitmen
  FOREIGN KEY (egitmen_id) REFERENCES egitmen ON DELETE CASCADE ON UPDATE RESTRICT,
  ADD CONSTRAINT fk_egitmen_brans_brans
  FOREIGN KEY (brans_id) REFERENCES brans ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE grup_dersi ADD CONSTRAINT fk_grup_dersi_brans
  FOREIGN KEY (brans_id) REFERENCES brans ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE ders_oturumu
  ADD CONSTRAINT fk_ders_oturumu_ders                                             -- bileşik FK
  FOREIGN KEY (ders_id, brans_id) REFERENCES grup_dersi (ders_id, brans_id)
  ON DELETE RESTRICT ON UPDATE RESTRICT,
  ADD CONSTRAINT fk_ders_oturumu_yetki                                            -- İK-04
  FOREIGN KEY (egitmen_id, brans_id) REFERENCES egitmen_brans (egitmen_id, brans_id)
  ON DELETE RESTRICT ON UPDATE RESTRICT,
  ADD CONSTRAINT fk_ders_oturumu_salon
  FOREIGN KEY (sube_id, salon_no) REFERENCES salon (sube_id, salon_no)
  ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE rezervasyon
  ADD CONSTRAINT fk_rezervasyon_uye
  FOREIGN KEY (uye_id) REFERENCES uye ON DELETE RESTRICT ON UPDATE RESTRICT,
  ADD CONSTRAINT fk_rezervasyon_oturum
  FOREIGN KEY (oturum_id) REFERENCES ders_oturumu ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE turnike_girisi
  ADD CONSTRAINT fk_turnike_girisi_uye
  FOREIGN KEY (uye_id) REFERENCES uye ON DELETE RESTRICT ON UPDATE RESTRICT,
  ADD CONSTRAINT fk_turnike_girisi_sube
  FOREIGN KEY (sube_id) REFERENCES sube ON DELETE RESTRICT ON UPDATE RESTRICT;

-- EXCLUDE (çakışma kuralları)
ALTER TABLE ders_oturumu
  ADD CONSTRAINT ex_ders_oturumu_egitmen                                          -- İK-04
  EXCLUDE USING gist (egitmen_id WITH =, tstzrange(baslangic, bitis) WITH &&),
  ADD CONSTRAINT ex_ders_oturumu_salon                                            -- İK-09
  EXCLUDE USING gist (sube_id WITH =, salon_no WITH =, tstzrange(baslangic, bitis) WITH &&);
ALTER TABLE paket_ucreti ADD CONSTRAINT ex_paket_ucreti_aralik                    -- İK-06
  EXCLUDE USING gist (paket_id WITH =, daterange(baslangic_tarihi, bitis_tarihi, '[]') WITH &&);
ALTER TABLE uyelik ADD CONSTRAINT ex_uyelik_aralik                                -- İK-15
  EXCLUDE USING gist (uye_id WITH =, daterange(baslangic_tarihi, bitis_tarihi, '[]') WITH &&);
ALTER TABLE uyelik_dondurma ADD CONSTRAINT ex_uyelik_dondurma_aralik              -- İK-16
  EXCLUDE USING gist (uyelik_id WITH =, daterange(baslangic_tarihi, bitis_tarihi, '[]') WITH &&);

-- Birincil anahtarın karşılamadığı FK sütunları için indeksler
CREATE INDEX ix_uye_tavsiye_eden     ON uye (tavsiye_eden_uye_id);
CREATE INDEX ix_uyelik_paket         ON uyelik (paket_id);
CREATE INDEX ix_uyelik_sube          ON uyelik (sube_id);
CREATE INDEX ix_egitmen_brans_brans  ON egitmen_brans (brans_id);
CREATE INDEX ix_grup_dersi_brans     ON grup_dersi (brans_id);
CREATE INDEX ix_ders_oturumu_ders    ON ders_oturumu (ders_id, brans_id);
CREATE INDEX ix_rezervasyon_oturum   ON rezervasyon (oturum_id);
CREATE INDEX ix_turnike_girisi_uye   ON turnike_girisi (uye_id, giris_zamani);
CREATE INDEX ix_turnike_girisi_sube  ON turnike_girisi (sube_id);
