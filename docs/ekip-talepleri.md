# Diğer Ekiplere İletilecekler

Mobil uygulamanın çalışması için diğer ekiplerden gerekenler. Sena iletince **Durum** sütununu günceller (Bekliyor → İletildi → Anlaşıldı / Değişti).

_Son güncelleme: 18.12.2026_

> Robotun yazılım/haberleşme tarafı (bağlantı adresi, mesaj biçimi) için öneri yazılmaz; uygulama bunları Ayarlar ekranından ve tek bir adaptör dosyasından karşılar (ADR-008, Sena kararı 30.11.2026).

## Robot yazılımı / elektronik ekibi (Bluetooth)

Robotun Bluetooth GATT düzeni ekipten alındı (18.12.2026, ADR-016) ve uygulamaya işlendi. Aşağıdakiler hâlâ açık:

| # | Soru | Neden | Durum |
|---|---|---|---|
| R1 | Şarj durumu (`3c4a0006`) hangi değerlerle gelecek? `1`/`0`, `CHARGING`/`NOT_CHARGING` gibi | Şarj görevinde (G3) şarjın başladığı anı yakalamak. Uygulama şimdilik `1/0`, `TRUE/FALSE` ve `CHARGING` değerlerini kabul ediyor. | Bekliyor |
| R2 | Eğim (`3c4a0005`) derece mi, hangi eksen, öne eğilme + mı? | Statik denge ve düşme (45°) ölçümü | Bekliyor |
| R3 | Pil (`3c4a0004`) için tam dolu ve boş gerilim kaç volt? Pil tipi ve hücre sayısı nedir? | Ekranda yüzde göstermek için. Bu bilgi gelene kadar uygulama gerilimi gösteriyor. | Bekliyor |
| R4 | Açılıştan beri geçen ms (`3c4a0008`) her saniye gönderiliyor mu? | Uygulama 1 Hz ölçümünü (Ö4-1) bu alanın güncellenme sıklığından yapıyor | Bekliyor |
| R5 | Robot, servis UUID'sini reklam paketinde yayınlıyor mu? Bluetooth cihaz adı ne? | Uygulama robotu bu servise göre tarıyor | Bekliyor |
| R6 | Robot düştüğünü ayrıca bildirecek mi (ör. bir durum alanı)? | Düşme şimdilik eğimden (≥ 45°) ve kameradan anlaşılıyor | Bekliyor |

## Mekanik ekip

| # | Talep | Neden | Ayrıntı | Durum |
|---|---|---|---|---|
| M1 | Robot gövdesine **ArUco işaretçisi** | Kameradan konum, mesafe (0,8–1,2 m), yön ve dönüş ölçümü (Ö4-2) | 10 × 10 cm, sözlük `DICT_4X4_50`, **ID 0**. Telefonun bakacağı yüzde, düz ve sabit; mat kâğıda basılmış, etrafında en az 1 cm beyaz boşluk. Kenar uzunluğu tam ölçülüp bize bildirilmeli. | Bekliyor |
| M2 | Şarj istasyonuna **ikinci ArUco işaretçisi** | Şarj görevinde (G3) ve bütünleşik görevde (G4) robotun istasyona yerleştiğini tespit | 10 × 10 cm, `DICT_4X4_50`, **ID 1**. İstasyonun kameraya bakan yüzünde, robotun yerleştiği noktanın hemen üstünde. | Bekliyor |
| M4 | İlaç kutusuna **üçüncü ArUco işaretçisi** | Kutunun düşüp düşmediğini otomatik tespit (Sena kararı; şartname 5.2 metrik) | 6 × 6 cm, `DICT_4X4_50`, **ID 2**. Kutunun kameraya bakan yüzünde; kutu robot üzerindeyken görünür olmalı. | Bekliyor |
| M5 | Robot işaretçisinin **yönü** sabit ve bildirilmiş olmalı | Yön ve mesafe hesabının eksen tanımı | İşaretçinin üst kenarı yukarıyı göstermeli; işaretçinin bulunduğu yüzün robotun ön/arka/yan yüzü mü olduğu bize yazılmalı. | Bekliyor |
| M3 | Robot ve istasyon işaretçileri kutuyu taşımaya engel olmamalı | İlaç kutusu gövdeye monte edilemiyor (şartname 4.1) | Robot işaretçisi (ID 0) gövdeye yapıştırılır; kutunun kendi işaretçisi ayrı (M4). | Bekliyor |

## Danışman / jüri (sorulabilecekler)

| # | Soru | Neden | Durum |
|---|---|---|---|
| D1 | Uygulamanın ölçüm tanımları ([U], `docs/task-criteria.md`) kabul edilir mi? | Şartnamede sayı olmayan yerlerde jüriyle aynı yorumu yapmak (ör. "hareketsiz" = 1 s'de ≤ 3 cm oynama; robot istasyonda = son durma konumu istasyon noktasına ≤ 20 cm) | Bekliyor |
| D2 | Kutu işaretçisi görünmediğinde test sonunda alınan kullanıcı onayı kabul edilir mi? | Kutu durumu artık otomatik (M4); beyan yalnız belirsiz durumda yedek | Bekliyor |
| D3 | Ö1-3 "1 m geri dönüp 3 s durma": robot geri geri mi gidecek, yoksa dönüp başlangıca mı gelecek? | G2'de "Geri" yönünün yorumu | Bekliyor |
| D4 | Bütünleşik görevde puanlanan sıra Ö5 mi (hedefte 5 s bekleme), yoksa 5.3 mü (başta 5 s denge)? | Uygulama Ö5'i esas aldı | Bekliyor |
