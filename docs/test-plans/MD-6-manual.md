# MD-6 Manuel test planı — kamera kaydı gerçek telefonda (Android + iPhone)

**Neden manuel:** Kamera eklentisi CI'da çalışmıyor; otomatik testler sahte kamerayla akışı doğruluyor (`docs/test-reports/MD-6.md`). Gerçek fps, video çözünürlüğü, 6 dakikalık kesintisiz kayıt, izin pencereleri, depolama, arka plan davranışı ve başlatma gecikmesi yalnız telefonda ölçülebilir.

**Gerekenler:** Bir Android telefon ve bir iPhone (finalde kullanılacak olan dahil), dizüstünde sahte robot (`docs/test-plans/MD-3-manual.md` Hazırlık), ikinci bir telefonda **salise gösteren kronometre**, bilgisayarda video bilgisini okumak için `ffprobe` (ya da VLC → Araçlar → Codec bilgisi). Testten önce uygulama **kaldırılıp yeniden kurulsun** (izin sıfırlansın).
**Süre:** telefon başına ~30 dk. Sonuçları en alttaki tabloya yazın (her adım için Android ve iPhone ayrı).

**Videoyu bilgisayara almak:** Video şimdilik uygulamanın geçici klasöründe (MD-11'e kadar). Geliştirici derlemesinde: Android `adb shell run-as edu.yildiz.cdtp.cdtp_app ls cache` → `adb exec-out run-as edu.yildiz.cdtp.cdtp_app cat cache/<dosya>.mp4 > v.mp4`; iPhone Xcode → Window → Devices → uygulama → Download Container → `tmp/`.

## Hazırlık
1. Sahte robotu `--scenario normal` ile başlatın; uygulamada bağlanıp Ana Panel'i (S2) açmaya hazır olun.

## Adımlar
| # | Ne yapılır | Beklenen |
|---|---|---|
| 1 | İlk kez S2'yi açın; kamera izni penceresinde **İzin ver**. | Pencere bir kez çıkar; ardından kart yok, Statik Denge seçiliyken Başlat etkin. |
| 2 | Uygulamayı kaldırıp kurun. S2'de izin penceresinde **Reddet** (Android: "İzin verme"). Ardından 5 s bekleyin. | Pencere **yeniden çıkmamalı** (inceleme Z2: Android'de hemen ikinci kez çıkıyorsa → Kaldı, kaç kez çıktığını yazın). "Kamera izni gerekli" kartı + "Ayarları aç"; Başlat pasif, altında "Kamera izni yok". |
| 3 | Uygulamayı arka plana alıp geri getirin (izin hâlâ reddedilmiş). | İzin penceresi çıkmamalı (Android 10 ve öncesinde özellikle bakın); kart duruyor. |
| 4 | "Ayarları aç" → sistem ayarlarında uygulamanın sayfası açılır → Kamera izni **ver** → geri gelin. (iPhone'da izin değişince iOS uygulamayı yeniden başlatabilir; S1'den bağlanıp S2'ye girin.) | Ayarlar **bu uygulamanın** sayfasında açılır; geri dönüşte (geri tuşu/kaydırma) uygulamaya gelinir; kart kaybolur, Başlat etkin. |
| 5 | Statik Denge → **Testi Başlat**. S4'te önizlemeye bakın. Kronometre telefonu kamera görüş alanında, saniye ve salise okunur olsun. Başlat'a bastığınız anda kronometreyi de başlatın. | S4 açılır, canlı önizleme görünür (siyah/donuk değil), sayaç akıcı (takılma yok), uyarı şeridi yok. |
| 6 | 60 s sonra "Testi Bitir"i 1 s basılı tutun. Videoyu bilgisayara alıp `ffprobe -v error -select_streams v:0 -show_entries stream=width,height,avg_frame_rate,nb_frames,duration v.mp4` çalıştırın. | **720p:** kısa kenar ≥ 720 (1280×720 ya da 720×1280). **fps:** `avg_frame_rate` ≥ 25 (en az 15 olmalı). Süre ≈ 60 s (± 1,5 s). Ses akışı yok. Değerleri yazın. |
| 7 | **Başlatma gecikmesi:** 6. adımdaki videonun ilk karesinde kronometrenin gösterdiği süreyi okuyun. | İlk karedeki kronometre değeri = Başlat ile kaydın başlaması arasındaki gecikme. **≤ 1,0 s** beklenir (> 2 s → Kaldı, şartname ±2 s). Başlat'a basınca önizlemenin kaç saniye donduğunu da not edin. |
| 8 | **Arka plan:** Yeni bir test başlatın; 10 s sonra uygulamayı ana ekrana alın, 10 s bekleyin, geri dönün; 10 s sonra bitirin (kronometre görüşte). | Geri dönünce S4 hâlâ açık, sayaç ~30 s gösteriyor, test bitirilebiliyor. Videoyu açın: arka planda geçen 10 s videoda **boşluk/donuk kare** olarak mı duruyor, yoksa video **20 s'ye mi kısalmış**? (Kısaldıysa video–test eşlemesi bozulur, inceleme Ö4.) Uygulama bir uyarı gösterdi mi? Yazın. |
| 9 | **Arka plan, kayıt yok:** S2'deyken uygulamayı arka plana alıp 5 s sonra geri dönün. | Kamera bırakılır (Android'de üst köşedeki yeşil nokta söner, iPhone'da yeşil nokta söner); dönünce 1–2 s içinde Başlat yeniden etkin. |
| 10 | **6 dakika:** Bütünleşik Görev'i (kalibrasyonlu geliştirici derlemesi; yoksa Statik Denge) başlatın, telefona dokunmadan **6 dk 10 s** bekleyin, sonra bitirin. Telefon şarjda değil. | Ekran kararmaz, sayaç 06:10'u geçer, uyarı şeridi çıkmaz, uygulama kapanmaz. Video: `duration` ≈ 370 s, `nb_frames / duration` ≥ 15, dosya boyutu (MB) yazın (depolama tahmini 1,5 MB/s ile karşılaştırma için). Telefonun ısınıp ısınmadığını, pilin kaç % düştüğünü yazın. |
| 11 | **Düşük depolama:** Telefonu büyük dosyalarla (ör. uzun video kopyaları) boş alan **< 640 MB** kalacak kadar doldurun; S2'yi açın. | Başlat pasif, altında "Depolama yetersiz: en az 640 MB boş alan gerekli". Dosyaları silip uygulamaya geri dönünce Başlat etkin olur. |
| 12 | **Kayıt sırasında depolama biter** (isteğe bağlı, 11'in devamı): boş alanı ~700 MB'a ayarlayıp 6 dk'lık test başlatın, test sürerken başka bir uygulamayla dosya kopyalayıp alanı doldurun. | Uygulama çökmez. S4'te ya da bitişte "Video kaydı…" uyarısı görülmeli (inceleme Z1: uyarı yoksa → Kaldı). |
| 13 | **Kamera başka uygulamada:** S2 açıkken kontrol merkezinden/hızlı ayarlardan el fenerini açın ya da başka bir kamera uygulamasını açıp dönün. | Dönünce kamera yeniden açılır ya da "Kamera açılamadı" + "Tekrar dene" kartı çıkar; "Tekrar dene" kamerayı açar. |
| 14 | **Büyük yazı:** Telefonun yazı boyutunu en büyüğe alın; 2. adımdaki kartı ve 12. adımdaki (ya da kamera kapalıyken başlatılan) S4 uyarı şeridini görün. TalkBack/VoiceOver açıkken kartın okunmasını dinleyin. | Kart ve şerit taşmıyor, "Ayarları aç" dokunulabilir; ekran okuyucu kart başlığını ve düğmeyi okuyor. |

## Sonuç
| # | Android (model, sürüm): Geçti / Kaldı, not | iPhone (model, iOS): Geçti / Kaldı, not |
|---|---|---|
| 1 | | |
| 2 | | |
| 3 | | |
| 4 | | |
| 5 | | |
| 6 | çözünürlük: · fps: · süre: | çözünürlük: · fps: · süre: |
| 7 | gecikme: s · donma: s | gecikme: s · donma: s |
| 8 | video süresi: s · uyarı: | video süresi: s · uyarı: |
| 9 | | |
| 10 | süre: · fps: · MB: · pil: % | süre: · fps: · MB: · pil: % |
| 11 | | |
| 12 | | |
| 13 | | |
| 14 | | |
