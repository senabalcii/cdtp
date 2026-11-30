# Sahte Robot (Mock Robot)

Uygulamayı robot olmadan geliştirmek ve test etmek için WebSocket sunucusu. **Mesaj biçimi yalnız test için bir yer tutucudur**; gerçek robotun biçimi robot ekibinindir ve uygulamada adaptörde karşılanır (ADR-008). Gönderdikleri: 1 Hz telemetri (`yaw_deg` dahil), anında şarj olayları (`charging_started` / `charging_stopped`), saat eşlemesi için `pong.robot_t_ms`. Robot donanımı olmadan uygulamayı geliştirmek ve test etmek için.

## Kurulum
```bash
pip install -r tools/mock_robot/requirements.txt
```

## Çalıştırma
```bash
python tools/mock_robot/mock_robot.py                       # normal, 0.0.0.0:8765
python tools/mock_robot/mock_robot.py --scenario dropout    # senaryo seç
python tools/mock_robot/mock_robot.py --list                # senaryoları listele
```
Uygulamada **Bağlantı ayarları**'na: Adres = bilgisayarın yerel IP'si (Android emülatöründe `10.0.2.2`), Port = `8765`, Yol = `/telemetry`.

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
