# Ç2 · Kavramsal model

Diyagram baştan sona Chen gösterimindedir; kaynağı `docs/er_diyagrami.dot`, büyük hâli `docs/er_diyagrami.pdf` dosyasıdır. Varlığın yanındaki (min,max), o varlığın bir örneğinin ilişkiye en az ve en çok kaç kez katıldığını söyler. Örnek: ÜYELİK yanındaki (1,1), her üyeliğin tam bir pakete ait olduğunu; ÜYELİK PAKETİ yanındaki (0,n), bir paketin hiç satılmamış ya da çok kez satılmış olabileceğini gösterir.

| Asgari yapı | Modeldeki karşılığı |
|---|---|
| 8 güçlü varlık | Kişi, Şube, Üyelik Paketi, Üyelik, Branş, Grup Dersi, Ders Oturumu, Turnike Girişi |
| Zayıf varlık (kısmi anahtar) | Salon (salon_no), Üyelik Dondurma (sira_no), Paket Ücreti (baslangic_tarihi) |
| 2 M:N ilişki, nitelikli | Rezervasyon yapar (durum, sira_no, talep_zamani, iptal_zamani); yetkindir (yetki_tarihi) |
| Öz-ilişki | Üye, üyeyi tavsiye eder: tavsiye eden (0,n), tavsiye edilen (0,1) |
| Uzmanlaşma | Kişi → Üye, Eğitmen; örtüşen ve tam |
| Bileşik nitelik | Kişi.ad_soyad (ad, soyad) |
| Çok değerli nitelik | Kişi.telefon |

Yabancı anahtar niteliği diyagramda yer almaz, dönüşümde ortaya çıkar (Ç3). Diyagramın gösteremediği kurallar (eğitmenin oturumun branşında yetkin olması, zaman çakışmaları, kontenjan) iş kuralı listesindedir.
