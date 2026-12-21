# Sahte Robot (Mock Robot)

Robotun ESP32'sini **Bluetooth LE** ile taklit eder (ADR-016). Robot ekibinin GATT düzeninin aynısıdır (18.12.2026):

- Servis: `3c4a0001-8e6c-4a9f-9c48-7e83b16f4d20`
- Her değer ayrı bir karakteristiktir (`3c4a0002` … `3c4a0009`). Değerler UTF-8 metindir; ölçülmeyen değer `NA` olarak gelir.

Gönderim düzeni:
- Bütün değerler saniyede bir gönderilir. Her turda en son açılıştan beri geçen milisaniye (`3c4a0008`) gider; uygulama bunu 1 Hz tik olarak sayar.
- Komut, eldiven bağlantısı ve şarj değişince beklemeden gönderilir.

## Kurulum
```bash
pip install -r tools/mock_robot/requirements.txt
```
Mac'te ilk çalıştırmada Terminal'e Bluetooth izni ver.

## Çalıştırma

Ekrandaki robot simülatörüyle birlikte kullanmak için: `python tools/mock_robot/mock_robot.py --sim`. Ayrıntılar: `tools/robot_sim/README.md`.

```bash
python tools/mock_robot/mock_robot.py                       # normal, değerler ölçülüyor
python tools/mock_robot/mock_robot.py --scenario charging   # senaryo seç
python tools/mock_robot/mock_robot.py --na                  # pil/eğim/şarj = NA (bugünkü yazılım gibi)
python tools/mock_robot/mock_robot.py --list                # senaryoları listele
```
Uygulamada şu adımları izle: **Bağlantı ayarları → Robotu tara**. Listeden **CDTP-Mock**'u seç, **Kaydet**'e bas, ardından **Bağlan**'a bas.

Senaryonun saati sahte robot açılınca başlar. Terminalde **Enter**'a basarsan senaryo baştan başlar; örneğin şarj 8 saniye sonra başlar.

`--transport ws` ile eski WebSocket modu da çalışır. Bu mod yalnız sahte robotun kendi testleri için var; uygulama bu modla bağlanmaz.

## Davranış
Tek bir sanal robot vardır: `seq`, `t_ms`, pil ve senaryo saati ilk bağlantıyla başlar ve istemci kopup yeniden bağlansa da devam eder (gerçek robot gibi). Birden çok istemci aynı veriyi alır.

## Olaylar
- Şarj olayları geçiş anında bir kez gönderilir, yeniden bağlanan istemciye **tekrar gönderilmez** (gerçek robot gibi). Geç bağlanan istemci şarj durumunu telemetrideki `battery.charging` alanından öğrenir.
- Telemetri, bir geçişi ancak o geçişin olayı gönderildikten sonra gösterir (olay → telemetri sırası belirlenimli).

## Senaryolar
| Ad | Ne yapar |
|---|---|
| `normal` | 1 Hz telemetri, robot dengede, küçük eğim gürültüsü |
| `dropout` | Her 15 s'de iki mesaj atlanır: mesajlar arasında 3 s boşluk (2 s kopma kuralını test eder) |
| `malformed` | Her 5. mesaj bozuk JSON, her 7. mesaj eksik alanlı |
| `charging` | 6. s'de istasyona yanaşır; şarj tam 8,0 s'de başlar, aynı anda `charging_started` olayı |
| `charge_cycle` | Şarj 8 s'de başlar, 14 s'de durur (14–18 s `state=docking`), 18 s'de yeniden başlar (başla/dur olayları) |
| `fall` | Eğim 10 s'de 60°'ye çıkar, sonra `state=fallen` |
| `turn` | 3–6 s arasında yerinde 0° → +90° döner (`yaw_deg`; + = sola, saat yönünün tersi) |
| `drive` | 3–13 s arasında ileri gider (`state=moving`), sonra durur |

## Test
```bash
cd tools/mock_robot && python -m pytest -q
```
