# Robot ↔ Mobil Uygulama Protokolü (TASLAK v0.2)

> **Durum: Taslak.** Elektronik ve Haberleşme ekibiyle anlaşılana kadar değişebilir. Onaylandığında sürüm v1.0 olur.

## Bağlantı
- Taşıma: WebSocket (`ws://<robot-ip>:8765/telemetry`)
- Önerilen ağ: Robot kendi erişim noktasını açar (SoftAP), ör. SSID `CDTP-ROBOT-<takım>`, robot IP `192.168.4.1`.
- Kodlama: UTF-8 JSON, mesaj başına tek nesne.
- Robot bağlantı kurulunca `hello`, ardından **1 Hz** `telemetry` gönderir.

## Robot → Uygulama

### hello
```json
{"type": "hello", "robot_id": "team-07", "fw": "0.3.1", "proto": "0.2"}
```

### telemetry (1 Hz)
```json
{
  "type": "telemetry",
  "seq": 1234,
  "t_ms": 5234100,
  "battery": {"percent": 82, "voltage": 11.6, "charging": false},
  "tilt_deg": -1.8,
  "yaw_deg": 12.4,
  "state": "balancing"
}
```
| Alan | Tip | Açıklama |
|---|---|---|
| `seq` | int | Her mesajda 1 artar; kayıp mesaj tespiti için |
| `t_ms` | int | Robotun açılıştan beri milisaniyesi |
| `battery.percent` | 0–100 | Pil düzeyi |
| `battery.voltage` | float, V | İsteğe bağlı |
| `battery.charging` | bool | Şarj devresinin CHG/STAT sinyalinden okunur |
| `tilt_deg` | float, derece | Gövde eğimi; 0 = dik, + = ileri |
| `yaw_deg` | float, derece | **v0.2.** Robotun yön açısı (IMU), açılıştaki yöne göre; + = sola dönüş (saat yönünün tersi), sürekli (360'ta sıfırlanmaz) |
| `state` | enum | `idle`, `balancing`, `moving`, `docking`, `charging`, `fallen` (isteğe bağlı, kamera tespitini doğrulamak için) |

### event (anında, v0.2)
Şarj durumu değiştiği **anda**, 1 Hz periyodu beklemeden gönderilir. `t_ms`, değişikliğin robot saatindeki anıdır. Olaylar telemetri `seq` sayacını **artırmaz**. Olay kaybolursa uygulama telemetrideki `charging` geçişini yedek olarak kullanır (`docs/task-criteria.md` T8).
```json
{"type": "event", "name": "charging_started", "t_ms": 5236480}
```
| `name` | Ne zaman |
|---|---|
| `charging_started` | CHG/STAT sinyali şarj başladı durumuna geçtiğinde |
| `charging_stopped` | CHG/STAT sinyali şarj durumundan çıktığında |

## Saat eşlemesi (v0.2)
Uygulama, robot saatini (`t_ms`) telefon saatine çevirmek için `ping`/`pong` kullanır: `pong` içinde robot kendi saatini de döner. Uygulama, en kısa gidiş-dönüşlü ölçümlerden ofseti hesaplar (ofset ≈ robot_t − (gönderim + RTT/2)).

## Uygulama → Robot

### ping (kopma tespiti)
```json
{"type": "ping", "t_ms": 1700000000000}
```
Robot `{"type": "pong", "t_ms": <aynı değer>, "robot_t_ms": <robotun o anki t_ms değeri>}` ile cevaplar (`robot_t_ms` v0.2).

> Şartname 5.1 gereği uygulama robota **hareket komutu göndermez**.

## Kopma kuralı
- Uygulama son telemetriden itibaren **1,5 s** içinde yeni mesaj gelmezse bağlantıyı "zayıf", **2 s** geçerse "koptu" sayar ve otomatik yeniden bağlanır.
- Kopmalar test kaydına zaman damgasıyla yazılır.

## Sürüm geçmişi
- **v0.2 (23.11.2026):** `yaw_deg`, `event` mesajı (`charging_started` / `charging_stopped`), `pong.robot_t_ms` ile saat eşlemesi. Nedeni: `docs/task-criteria.md` v2.
- v0.1 (23.11.2026): ilk taslak.

## Açık sorular (elektronik ekibine)
1. Robot tarafı kart: ESP32 mi, Raspberry Pi mi?
2. SoftAP mı, ortak bir modem mi kullanılacak?
3. `charging` bilgisi CHG/STAT pininden okunabilecek mi?
4. Eğimin işaret yönü (+ ileri mi geri mi)?
5. `yaw_deg` IMU'dan sürekli (sarmalanmadan) gönderilebilir mi? Kayma (drift) 5 dakikada kaç derece?
6. CHG/STAT değişimi kesmeyle (interrupt) yakalanıp hemen `event` gönderilebilir mi?
