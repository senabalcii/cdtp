# Diğer Ekiplere İletilecekler

Mobil uygulamanın çalışması için diğer ekiplerden gerekenler. Sena iletince **Durum** sütununu günceller (Bekliyor → İletildi → Anlaşıldı / Değişti).

_Son güncelleme: 23.11.2026_

## Mekanik ekip

| # | Talep | Neden | Ayrıntı | Durum |
|---|---|---|---|---|
| M1 | Robot gövdesine **ArUco işaretçisi** | Kameradan konum, mesafe (0,8–1,2 m), yön ve dönüş ölçümü (Ö4-2) | 10 × 10 cm, sözlük `DICT_4X4_50`, **ID 0**. Telefonun bakacağı yüzde, düz ve sabit; mat kâğıda basılmış, etrafında en az 1 cm beyaz boşluk. Kenar uzunluğu tam ölçülüp bize bildirilmeli. | Bekliyor |
| M2 | Şarj istasyonuna **ikinci ArUco işaretçisi** | Şarj görevinde (G3) ve bütünleşik görevde (G4) robotun istasyona yerleştiğini tespit | 10 × 10 cm, `DICT_4X4_50`, **ID 1**. İstasyonun kameraya bakan yüzünde, robotun yerleştiği noktanın hemen üstünde. | Bekliyor |
| M4 | İlaç kutusuna **üçüncü ArUco işaretçisi** | Kutunun düşüp düşmediğini otomatik tespit (Sena kararı; şartname 5.2 metrik) | 6 × 6 cm, `DICT_4X4_50`, **ID 2**. Kutunun kameraya bakan yüzünde; kutu robot üzerindeyken görünür olmalı. | Bekliyor |
| M5 | Robot işaretçisinin **yönü** sabit ve bildirilmiş olmalı | Yön ve mesafe hesabının eksen tanımı | İşaretçinin üst kenarı yukarıyı göstermeli; işaretçinin bulunduğu yüzün robotun ön/arka/yan yüzü mü olduğu bize yazılmalı. | Bekliyor |
| M3 | Robot ve istasyon işaretçileri kutuyu taşımaya engel olmamalı | İlaç kutusu gövdeye monte edilemiyor (şartname 4.1) | Robot işaretçisi (ID 0) gövdeye yapıştırılır; kutunun kendi işaretçisi ayrı (M4). | Bekliyor |

## Elektronik ve Haberleşme ekibi

| # | Talep | Neden | Ayrıntı | Durum |
|---|---|---|---|---|
| E1 | Robot tarafında **WebSocket sunucusu** | Uygulama robota Wi-Fi ile bağlanır (ADR-002) | `ws://<robot-ip>:8765/telemetry`, JSON mesajlar. Sözleşme: `docs/protocol.md` (taslak v0.2). Referans uygulama: `tools/mock_robot/mock_robot.py`. | Bekliyor |
| E2 | **1 Hz telemetri** | Şartname 5.2, Ö4-1 | `seq`, `t_ms`, `battery.percent`, `battery.charging`, `tilt_deg`, isteğe bağlı `state`. | Bekliyor |
| E3 | `battery.charging` **CHG/STAT sinyalinden** okunmalı | Şarj başlangıcı 5 s içinde tespit (Ö3-3, G3); yazılımla uydurulmamalı | Şarj devresinin donanımsal durum çıkışı bir GPIO'dan okunup telemetriye konmalı. | Bekliyor |
| E4 | `ping` mesajına `pong` ile cevap | Uygulama 2 s kopma kuralını izler | Gelen `t_ms` değeri aynen geri gönderilir. | Bekliyor |
| E6 | Telemetriye **`yaw_deg`** (yön açısı) | Dönüş ve yön ölçümü; tek etiket 45–90° dönüşte görünmez (Sena kararı) | IMU'dan, derece, sürekli. Protokol v0.2. | Bekliyor |
| E7 | Şarj değişiminde **anında olay mesajı** | 5,0 s şarj sınırını 1 Hz'den bağımsız, hassas ölçmek (Sena kararı) | `{"type":"event","name":"charging_started","t_ms":…}`; `pong` içinde `robot_t_ms`. Protokol v0.2. | Bekliyor |
| E5 | Robota **hareket komutu kabul edilmez** | Şartname 5.1: telefondan manuel komut yasak | Uygulama yalnız okur. | Bilgi |

**Cevap beklenen sorular:**
1. Robot tarafı kart: ESP32 mi, Raspberry Pi mi?
2. Robot kendi Wi-Fi erişim noktasını (SoftAP) mı açacak, ortak bir modeme mi bağlanacak? Öneri: SoftAP, SSID `CDTP-ROBOT-<takım>`, IP `192.168.4.1`.
3. `charging` bilgisi CHG/STAT pininden okunabiliyor mu?
4. Eğim işareti: robot **ileri** eğildiğinde `tilt_deg` pozitif mi?
5. `yaw_deg` IMU'dan sürekli (360'ta sıfırlanmadan) gönderilebilir mi? 5 dakikadaki kayma (drift) ne kadar?
6. CHG/STAT değişimi kesmeyle yakalanıp hemen `event` mesajı gönderilebilir mi?

## Kontrol ve Otomasyon ekibi

| # | Talep | Neden | Ayrıntı | Durum |
|---|---|---|---|---|
| K1 | Telemetride `state` alanı (isteğe bağlı) | Kameranın hareket tespitini doğrulamak, düşmeyi kesin yakalamak | `idle`, `balancing`, `moving`, `docking`, `charging`, `fallen`. | Bekliyor |
| K2 | Eğim açısı denge denetleyicisinin kullandığı değerle aynı olmalı | Uygulamadaki eğim ile robotun gerçek durumu tutarlı olmalı | Derece, 0 = dik. | Bekliyor |

## Danışman / jüri (sorulabilecekler)

| # | Soru | Neden | Durum |
|---|---|---|---|
| D1 | Uygulamanın ölçüm tanımları ([U], `docs/task-criteria.md`) kabul edilir mi? | Şartnamede sayı olmayan yerlerde jüriyle aynı yorumu yapmak (ör. "hareketsiz" = 1 s'de ≤ 3 cm oynama; robot istasyonda = son durma konumu istasyon noktasına ≤ 20 cm) | Bekliyor |
| D2 | Kutu işaretçisi görünmediğinde test sonunda alınan kullanıcı onayı kabul edilir mi? | Kutu durumu artık otomatik (M4); beyan yalnız belirsiz durumda yedek | Bekliyor |
| D3 | Ö1-3 "1 m geri dönüp 3 s durma": robot geri geri mi gidecek, yoksa dönüp başlangıca mı gelecek? | G2'de "Geri" yönünün yorumu | Bekliyor |
| D4 | Bütünleşik görevde puanlanan sıra Ö5 mi (hedefte 5 s bekleme), yoksa 5.3 mü (başta 5 s denge)? | Uygulama Ö5'i esas aldı | Bekliyor |
