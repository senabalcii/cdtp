# Sahte Robot (Mock Robot)

`docs/protocol.md` v0.1'i birebir uygulayan WebSocket sunucusu. Robot donanımı olmadan uygulamayı geliştirmek ve test etmek için.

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
Telefon bilgisayarla aynı Wi-Fi ağındaysa uygulamada robot adresi olarak bilgisayarın yerel IP'sini girin (ör. `192.168.1.34`).

## Davranış
Tek bir sanal robot vardır: `seq`, `t_ms`, pil ve senaryo saati ilk bağlantıyla başlar ve istemci kopup yeniden bağlansa da devam eder (gerçek robot gibi). Birden çok istemci aynı veriyi alır.

## Senaryolar
| Ad | Ne yapar |
|---|---|
| `normal` | 1 Hz telemetri, robot dengede, küçük eğim gürültüsü |
| `dropout` | Her 15 s'de iki mesaj atlanır: mesajlar arasında 3 s boşluk (2 s kopma kuralını test eder) |
| `malformed` | Her 5. mesaj bozuk JSON, her 7. mesaj eksik alanlı |
| `charging` | 6. s'de istasyona yanaşır, 8. s'den itibaren `charging=true` |
| `fall` | Eğim 10 s'de 60°'ye çıkar, sonra `state=fallen` |

## Test
```bash
cd tools/mock_robot && python -m pytest -q
```
