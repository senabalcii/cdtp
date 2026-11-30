# MD-3 Manuel test planı — gerçek telefonla bağlantı

**Neden manuel:** Otomatik testler sahte bağlantı ve CI'daki yerel (127.0.0.1) sahte robotla koşuyor. Telefonun Wi-Fi'ı, işletim sistemi izinleri (Android İnternet izni, iOS yerel ağ izni), ekranın gerçek boyutu ve gerçek ağ gecikmesi yalnız telefonda görülebilir.

**Gerekenler:** Dizüstü bilgisayar (Python 3 + `pip install -r tools/mock_robot/requirements.txt`), Android ya da iOS telefon, ikisinin bağlı olduğu aynı Wi-Fi ağı, kronometre (telefonun kendi saati değil; ikinci bir telefon ya da bilgisayar ekranı).

**Süre:** ~15 dk. Her adımın sonucunu (Geçti / Kaldı + not) en alttaki tabloya yazın.

## Hazırlık
0. Uygulamayı **release** derlemesiyle kurun (`flutter build apk --release` → telefona yükleyin; iOS'ta `flutter run --release`). Debug derlemesi İnternet iznini kendiliğinden verdiği için release ayrıca denenmeli (inceleme Z2).
1. Dizüstünün IP adresini bulun: Windows `ipconfig` (IPv4 Address), macOS `ipconfig getifaddr en0`, Linux `hostname -I`. Ör. `192.168.1.23`.
2. Dizüstünde sahte robotu başlatın:
   ```
   cd tools/mock_robot
   python mock_robot.py --host 0.0.0.0 --port 8765 --scenario normal
   ```
   "listening on ws://0.0.0.0:8765/telemetry" yazısını görün. Güvenlik duvarı sorarsa özel ağda izin verin.

## Adımlar
| # | Ne yapılır | Beklenen |
|---|---|---|
| 1 | Uygulamayı ilk kez açın. | "Robota Bağlan" ekranı; bağlantı adresi "Henüz girilmedi", **Bağlan** pasif. Metinler Türkçe. |
| 2 | Ayarlar'da (dişli) Adres = dizüstünün IP'si (ör. `192.168.1.23`), Port = `8765`, Yol = `/telemetry` girip **Kaydet**, sonra **Bağlan**'a basın. | iOS'ta yerel ağ izni sorulur → İzin ver; gerekçe metni Türkçe olmalı ("Robota yerel Wi-Fi ağı üzerinden bağlanmak için gerekli."). Kısa süre "Bağlanıyor…", ardından 2 s içinde yeşil **✓ Bağlı**. Robot: `mock-robot`, Firmware: `mock-1.0`. |
| 3 | 10 s bekleyin. | Veri sıklığı "1,0 Hz" (0,9–1,1), Kayıp mesaj "0". |
| 4 | Dizüstünde sahte robotu **Ctrl+C** ile durdurun; kronometreyi o anda başlatın. | En geç ~2 s içinde turuncu **Zayıf – veri gecikiyor**, ardından kırmızı **Koptu** (son veriden itibaren 2 s, Ctrl+C'den itibaren en fazla ~3 s). Uygulama donmaz, çökmez. |
| 5 | Ctrl+C'den **3 s** sonra robotu aynı komutla yeniden başlatın. Hiçbir şeye dokunmayın. | Birkaç saniye içinde kendiliğinden **Bağlı**. Kayıp mesaj "0" kalır (yeni başlayan robot `seq`'e 1'den başlar). |
| 6 | Robotu durdurun ve **30 s** kapalı bırakın, sonra yeniden başlatın. | 30 s boyunca "Koptu"; adres alanının altında "Robota ulaşılamadı…" görünebilir. Telefon ısınmaz, uygulama yavaşlamaz. Robot dönünce kendiliğinden **Bağlı**. |
| 7 | Robotu `--scenario dropout` ile başlatın (adım 2'deki komutta `normal` yerine `dropout`), uygulamada bağlı kalın, 20 s izleyin. | Her 15 s'de bir: **Zayıf** → **Koptu** → kendiliğinden **Bağlı**; Kayıp mesaj her döngüde 2 artar. |
| 8 | Bağlıyken **Devam**'a basın. | "Ana Panel" açılır; üstte durum rozeti (simge + yazı + Hz). Robotu Ctrl+C ile durdurun → rozet "Koptu" olur. Robotu başlatın → "Bağlı". Geri dönün. |
| 9 | Telefonun Wi-Fi'ını kapatıp 5 s sonra açın (robot çalışıyor). | Wi-Fi kapalıyken "Koptu"; açılınca kendiliğinden "Bağlı". |
| 10 | Uygulamayı ekranı kapatıp 1 dk arka planda bırakın, sonra açın. | Ya "Bağlı"ya döner ya da "Koptu" görünüp kendiliğinden toparlanır. Çökme yok. (Gözlem; davranışı not edin.) |
| 11 | **Bağlantıyı kes**'e basın, 1 dk bekleyin, **Bağlan**'a basın. | "Bağlanıyor…" → "Bağlı"; Kayıp mesaj 0'dan başlar, artmaz (inceleme Z1 düzeltildi). |
| 12 | Uygulamayı tamamen kapatın (son uygulamalardan kaydırın) ve yeniden açın. | S1'de adım 2'de kaydedilen adres görünür. |
| 13 | Ayarlar'da Adres = `abc def`, Port = `99999` girip **Kaydet**. | Alanların altında Türkçe hata; kaydedilmez, ekran açık kalır. |
| 14 | Ayarlar'da yanlış ama geçerli bir IP (ör. `192.168.1.250`), Port = `8765`, Yol = `/telemetry` girip **Kaydet**, sonra **Bağlan**. | ~3 s sonra "Robota ulaşılamadı. Wi-Fi ağını ve adresi kontrol edin."; uygulama denemeye devam eder; **Bağlantıyı kes** ile durdurulabilir. |
| 15 | Tüm ekranları gezin (S1 her durum, Ana Panel). | Robotu hareket ettiren hiçbir buton/kaydırıcı/joystick yok (İleri, Geri, Sağa, Sola, Dur vb.). |
| 16 | Telefonun yazı boyutunu en büyüğe alın, S1'i açın. | Yazılar kesilmez, ekran kaydırılabilir, butonlar parmakla rahat basılır. |

## Sonuç tablosu
| # | Sonuç | Not (telefon modeli, OS sürümü, ölçülen süre) |
|---|---|---|
| 0 | | |
| 1 | | |
| 2 | | |
| 3 | | |
| 4 | | |
| 5 | | |
| 6 | | |
| 7 | | |
| 8 | | |
| 9 | | |
| 10 | | |
| 11 | | |
| 12 | | |
| 13 | | |
| 14 | | |
| 15 | | |
| 16 | | |
