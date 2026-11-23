# Robot ↔ Mobil Uygulama Protokolü (TASLAK v0.1)

> **Durum: Taslak.** Elektronik ve Haberleşme ekibiyle anlaşılana kadar değişebilir. Onaylandığında sürüm v1.0 olur.

## Bağlantı
- Taşıma: WebSocket (`ws://<robot-ip>:8765/telemetry`)
- Önerilen ağ: Robot kendi erişim noktasını açar (SoftAP), ör. SSID `CDTP-ROBOT-<takım>`, robot IP `192.168.4.1`.
- Kodlama: UTF-8 JSON, mesaj başına tek nesne.
- Robot bağlantı kurulunca `hello`, ardından **1 Hz** `telemetry` gönderir.

## Robot → Uygulama

### hello
```json
{"type": "hello", "robot_id": "team-07", "fw": "0.3.1", "proto": "0.1"}
```

### telemetry (1 Hz)
```json
{
  "type": "telemetry",
  "seq": 1234,
  "t_ms": 5234100,
  "battery": {"percent": 82, "voltage": 11.6, "charging": false},
  "tilt_deg": -1.8,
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
| `state` | enum | `idle`, `balancing`, `moving`, `docking`, `charging`, `fallen` (isteğe bağlı, kamera tespitini doğrulamak için) |

## Uygulama → Robot

### ping (kopma tespiti)
```json
{"type": "ping", "t_ms": 1700000000000}
```
Robot `{"type": "pong", "t_ms": <aynı değer>}` ile cevaplar.

> Şartname 5.1 gereği uygulama robota **hareket komutu göndermez**.

## Kopma kuralı
- Uygulama son telemetriden itibaren **1,5 s** içinde yeni mesaj gelmezse bağlantıyı "zayıf", **2 s** geçerse "koptu" sayar ve otomatik yeniden bağlanır.
- Kopmalar test kaydına zaman damgasıyla yazılır.

## Açık sorular (elektronik ekibine)
1. Robot tarafı kart: ESP32 mi, Raspberry Pi mi?
2. SoftAP mı, ortak bir modem mi kullanılacak?
3. `charging` bilgisi CHG/STAT pininden okunabilecek mi?
4. Eğimin işaret yönü (+ ileri mi geri mi)?
