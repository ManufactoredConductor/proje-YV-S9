# Ç1 · Gereksinimler ve iş kuralları

Senaryo: S9 Spor salonu ve grup dersleri · VTYS: PostgreSQL 19.0 · Ekip: Yusuf Veisoğlu (ekip no: atanmadı)

## Senaryo anlatımı

Birden çok ilde şubesi olan bir spor salonu zinciri üyelik satar ve grup dersleri düzenler. Her şubede numaralı salonlar bulunur. Salon numarası yalnız kendi şubesi içinde anlamlıdır.

Sistemde kayıtlı her kişi üye, eğitmen ya da ikisi birdendir. Kişinin adı, soyadı, e-postası, doğum tarihi ve istenen sayıda telefonu tutulur. Bir üye başka üyeleri tavsiye edebilir. Kimin kimi getirdiği zincir boyunca izlenir.

Üyelik bir paket üzerinden satılır. Paket, süreyi (ay) ve şube kapsamını (tek şube ya da tüm şubeler) belirler. Paket ücreti zamanla değişir. Eski ücretler silinmez, geçerlilik aralığıyla saklanır ve bir üyeliğin geliri satıldığı günkü ücretle raporlanır. Üye üyeliğini dondurabilir; dondurulan gün kadar bitiş tarihi uzar.

Her grup dersi bir branşa bağlıdır (ör. Pilates Başlangıç dersi Pilates branşındadır). Eğitmenler belirli branşlarda yetkilidir. Dersin takvimdeki her tekrarı bir oturumdur: tarihi, saati, salonu, eğitmeni ve kontenjanı vardır.

Üyeler oturumlara rezervasyon yapar. Kontenjan doluysa istek, sıra numarasıyla bekleme listesine düşer. Kayıtlı bir üye iptal edince listenin başındaki üye otomatik kaydedilir. Geç iptal ve gelmeme cezadır; cezası biriken üye bir süre rezervasyon yapamaz.

Üye salona turnikeden girer. Geçerli üyeliği olmayan, üyeliği dondurulmuş ya da o şube kapsamında bulunmayan üye geçemez.

Yönetim; doluluk, gelir, devam ve üye tutma raporları ister. Üyelik, rezervasyon ve ücret üzerindeki her değişikliğin kim tarafından ne zaman yapıldığı izlenir.

## İş kuralları

İK-01 – İK-05 senaryonun zorunlu kurallarıdır ve yönergedeki metniyle alınmıştır. İK-06 ve İK-07 varyasyon kurallarıdır.

| İK | Kural |
|---|---|
| İK-01 | Paket şube kapsamını (tek şube ya da tüm şubeler) ve süreyi belirler; süresi dolmuş üye turnikeden geçemez ve rezervasyon yapamaz. |
| İK-02 | Oturum kontenjanı dolunca rezervasyon bekleme listesine sıra numarasıyla düşer; bir iptalde listenin başındaki üye otomatik kaydedilir. |
| İK-03 | Oturuma 2 saatten az kala iptal ya da gelmeme ceza sayılır; 30 günde 3 ceza alan üye 7 gün rezervasyon yapamaz. |
| İK-04 | Eğitmen aynı saatte iki oturumda olamaz ve yalnız yetkin olduğu branşta ders verir. |
| İK-05 | Üyelik yılda en çok 30 gün dondurulabilir ve dondurulan gün bitiş tarihine eklenir. Bir üye başka üyeyi tavsiye edebilir; tavsiye zinciri izlenir. |
| İK-06 | (V2) Ücret değişiklikleri geçerlilik aralığıyla tutulur ve aralıklar çakışmaz; geçmiş işlemler işlem anındaki ücretle raporlanır. |
| İK-07 | (V4) Üyelik, rezervasyon ve paket ücreti tablolarındaki her INSERT, UPDATE ve DELETE; eski ve yeni değerleriyle (JSON), kimin ve ne zaman yaptığıyla denetim tablosuna yazılır. |
| İK-08 | Salon bir şubeye aittir; salon numarası o şube içinde tekildir. |
| İK-09 | Aynı salonda zamanca çakışan iki oturum açılamaz. |
| İK-10 | Bir oturum en az 30 dakika, en çok 3 saat sürer. |
| İK-11 | Bir üye aynı oturuma en çok bir rezervasyon yapar; iptal ettiği oturuma yeniden kaydolamaz. |
| İK-12 | Bekleyen her rezervasyonun sıra numarası vardır ve bu numara oturum içinde tekildir; kaydı kesinleşenin sıra numarası olmaz. |
| İK-13 | Üye kendini tavsiye edemez; tavsiye zincirinde döngü oluşamaz. |
| İK-14 | E-posta kişiye özeldir; büyük/küçük harf farkı ayrı adres sayılmaz. E-posta bildirmek zorunlu değildir. |
| İK-15 | Bir üyenin üyelik dönemleri birbiriyle çakışamaz. |
| İK-16 | Bir üyeliğin dondurma aralıkları çakışmaz ve üyelik süresi içinde kalır. |
| İK-17 | Her kişi üye, eğitmen ya da ikisi birdendir; hiçbiri olmayan kişi kaydı bulunmaz. |
| İK-18 | Rezervasyon talebi ve iptali oturum başlamadan yapılır; iptal zamanı yalnız iptal edilen kayıtta bulunur ve talepten önce olamaz. |
