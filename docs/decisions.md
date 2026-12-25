# Teknik Kararlar (ADR)

Her karar: bağlam, karar, sonuç. Yeni karar en alta eklenir.

## ADR-001 Uygulama çatısı: Flutter
- **Bağlam:** Uygulama hem Android hem iOS'ta çalışmalı (Sena'nın kararı, 23.11.2026). Kamera, video kaydı ve kare bazlı görüntü işleme gerekiyor.
- **Karar:** Flutter (stable kanal), Dart.
- **Sonuç:** Tek kod tabanı; `camera` paketiyle kare akışı; görüntü işleme için OpenCV bağlaması (`opencv_dart`) kullanılabilir. iOS derlemesi için Mac veya bulut derleme (Codemagic / EAS benzeri) gerekecek.

## ADR-002 Robot bağlantısı: Wi-Fi + WebSocket + JSON
- **Bağlam:** Haberleşme Wi-Fi olacak (Sena'nın kararı). 1 Hz telemetri, 2 s'den uzun kopmama şartı var.
- **Karar:** Uygulama Wi-Fi üzerinden robota istemci olarak bağlanır. **ADR-016 ile yerini Bluetooth LE aldı.** **ADR-008 ile güncellendi:** bağlantı adresi ve mesaj biçimi uygulamada sabit değildir.
- **Sonuç:** Robot ve telefon aynı ağda olmalı.

## ADR-003 Kamera takibi: ArUco işaretçisi
- **Bağlam:** Kameradan konum, mesafe (0,8–1,2 m), yön ve dönüş tespiti gerekiyor. İşaretsiz takip ışık ve arka plana çok duyarlı.
- **Karar:** Robot gövdesinin kameraya bakan yüzüne bilinen boyutta bir ArUco işaretçisi yapıştırılır. Mesafe, işaretçinin bilinen kenar uzunluğundan ölçeklenir; yön ve dönüş, işaretçinin poz/açısından çıkarılır.
- **Sonuç:** Kontrol/mekanik ekibinden işaretçi için yer istenmeli (Sena'ya sorulacak). Yedek yöntem: zemine konan referans işaretçisiyle düzlem kalibrasyonu.

## ADR-004 Değiştirilemez sonuç kaydı
- **Bağlam:** Ö4-4: sonuç sonradan elle "geçti" yapılamamalı.
- **Karar:** Her test kaydı (ölçümler + karar + video dosya özeti) tek bir JSON olarak yazılır; video dosyasının ve JSON'un SHA-256 özeti alınır, kayıtlar önceki kaydın özetini de içeren bir zincir (hash chain) oluşturur. Uygulamada sonucu düzenleyen bir arayüz bulunmaz.
- **Sonuç:** Rapor ekranı özet doğrulamasını gösterir ("Kayıt bütünlüğü: doğrulandı"). Rapor PDF/JSON olarak dışa aktarılabilir.

## ADR-005 Sahte robot ile geliştirme
- **Bağlam:** Robot donanımı dönem ortasına kadar hazır olmayacak.
- **Karar:** `tools/mock_robot/` altında protokolü birebir uygulayan bir sahte WebSocket sunucusu (Python). Senaryolar: normal, kopma, bozuk veri, şarj başlangıcı, yüksek eğim.
- **Sonuç:** Tüm bağlantı testleri ve demo bu sunucu ile robot olmadan yapılabilir. Sahte robotun mesaj biçimi yalnız test içindir, robot ekibine öneri değildir (ADR-008).

## ADR-006 Material kütüphanesi: `material_ui` paketi
- **Bağlam:** Flutter 3.47'den itibaren `package:flutter/material.dart` kullanımdan kaldırıldı (deprecated); Material bileşenleri ayrı `material_ui` paketine taşındı. `flutter analyze` bu uyarılarla başarısız oluyor.
- **Karar:** Tüm içe aktarmalar `package:material_ui/material_ui.dart`; yerelleştirme `GlobalMaterialLocalizations.delegates` (material_ui) ile. `flutter_localizations` doğrudan kullanılmıyor.
- **Sonuç:** Yeni kod `package:flutter/material.dart` içe aktarmaz. Eski içe aktarma kullanan bir üçüncü parti paket gerekirse `MaterialUiCompatibilityBridge` değerlendirilir.

## ADR-007 Robot bağlantı katmanı ve durum yönetimi
- **Bağlam:** MD-3 ile ilk canlı durum (bağlantı) geldi; ileride telemetri, kamera ve değerlendirme aynı durumu paylaşacak.
- **Karar:** Ek durum yönetimi paketi yok; `ChangeNotifier` + `ListenableBuilder`. Protokol ayrıştırma (`data/robot/robot_messages.dart`), bağlantı izleme (`domain/link/link_monitor.dart`) ve saat eşleme (`domain/link/clock_sync.dart`) saf Dart; zaman dışarıdan verilir. Zaman kaynağı `package:clock` (testlerde `fake_async` ile kontrol edilir). WebSocket için `web_socket_channel`, adres için `shared_preferences`.
- **Sonuç:** Uygulamanın gönderebildiği tek mesaj `ping` (`OutgoingMessages`); hareket komutu API'de yok (şartname 5.1). Bağlantı "Koptu" olduğunda yeni bir soket açılır ama durum, veri gelene kadar "Koptu" kalır. Entegrasyon testleri CI'da gerçek sahte robota bağlanır.

## ADR-008 Bağlantı ayarları ve protokol adaptörü (robot tarafı tanımlanmaz)
- **Bağlam:** Sena (30.11.2026): Robotun bağlantı uç noktaları ve mesaj biçimi robot ekibinindir; biz yalnız uygulamaya odaklanırız. Daha önce yazılan protokol önerisi (`docs/protocol.md`) ve elektronik/kontrol ekiplerine talepler kaldırıldı.
- **Karar:**
  - Kodda varsayılan IP, port ya da yol yok. Kullanıcı **Bağlantı ayarları** ekranında adres, port ve (isteğe bağlı) yolu girer; değer cihazda saklanır. Ayar girilmeden "Bağlan" pasiftir.
  - Mesaj biçimi tek bir adaptör arayüzünde: `RobotProtocol` (`app/lib/data/robot/robot_protocol.dart`) → `decode` (çerçeve → uygulama mesajı) ve `encodePing`. Uygulamanın geri kalanı yalnız `RobotMessage` türlerini görür. Şimdiki `JsonRobotProtocol`, sahte robotla test için yer tutucudur; robot ekibinin biçimi belli olunca yalnız bu dosya uyarlanır.
  - Bağlantı türü şimdilik WebSocket (`robot_connection.dart`); başka bir tür gerekirse `RobotConnector` yeni bir uygulamayla değiştirilir.
- **Sonuç:** Uygulamanın ihtiyaç duyduğu veriler (pil, şarj durumu, eğim, yön açısı, şarj başlangıç anı) `RobotMessage` türlerinde tanımlıdır; robotun bunları nasıl gönderdiği adaptörün işidir.

## ADR-009 Test akışı: görev kataloğu, başlatma kapısı, kayıt arayüzü (MD-5)
- **Bağlam:** MD-5 görev seçimini ve Başlat/Bitir akışını getiriyor; kamera (MD-6) ve kalibrasyon (MD-7) henüz yok.
- **Karar:**
  - Görevler `TaskKind` (G1–G4), bir test `TestRun` (görev, beklenen yön, başlangıç/bitiş zamanı, kalibrasyon var mı): saf Dart, `lib/domain/task/test_task.dart`.
  - "Testi Başlat"ın pasif olma nedeni tek fonksiyonda (`startBlockFor`), şu sırayla: robot bağlı değil → görev seçilmedi → kalibrasyon gerekli → istasyon noktası gerekli (G3, G4) → beklenen yön seçilmedi (G2). G2'de yön için varsayılan yok; yanlış bir varsayılan testi sessizce bozabilirdi.
  - S2b ve S2 kart metinleri `task_catalog.dart`'ta, tüm sayılar `SpecConfig`'ten okunarak üretilir; S2b'de gösterilen `task-criteria.md` eşikleri `SpecConfig`'e eklendi; yalnız değerlendirmede kullanılanlar (T0 filtre süreleri, T9 uyarı eşiği, T10 kamera yedeği, kutu belirsizliği) MD-8/MD-10 ile eklenecek.
  - Video kaydı `TestRecorder` arayüzü arkasında; başlangıç zaman damgası alındıktan hemen sonra `start(run)` çağrılır. MD-6'ya kadar `NoTestRecorder` (kayıt yapmaz). Kalibrasyon durumu `TestSetupController.calibration` üzerinden gelir, MD-7 doldurur.
  - "Testi Bitir" 1 s basılı tutulunca çalışır (`SpecConfig.finishHoldDuration`); S4'te geri hareketi kapalı, ekran açık tutulur (`wakelock_plus`, `ScreenAwake` arayüzü).
  - G2 yönü her testten sonra sıfırlanır; bir önceki seçim varsayılan gibi kalmaz.
- **Sonuç:** MD-6 ve MD-7 yalnız bu arayüzleri doldurur, akış değişmez. Test bitince sonuç ekranı (S5/S6) MD-10/MD-11 ile gelir; şimdilik S2'ye dönülür ve süre bildirimi gösterilir.

## ADR-010 Kamera kaydı ve kare akışı (MD-6)
- **Bağlam:** Test boyunca video kanıtı (Ö4-4) ve aynı anda ölçüm için kare akışı (≥ 15 fps) gerekiyor. CI'da kamera yok.
- **Karar:**
  - `camera` eklentisi; arka kamera, `ResolutionPreset.high` (720p), ses yok. Video ve analiz kareleri **aynı anda** `startVideoRecording(onAvailable:)` ile alınır (ayrı bir kare akışı açılmaz).
  - Kamera `CameraService` arayüzü arkasında (`data/camera/`); testler sahte kamerayla çalışır. Gerçek eklenti yalnız telefonda denenebilir (manuel plan).
  - Zaman eşleme: `FrameLog` her analiz karesine test başlangıcına göre süre verir; videonun ilk karesinin test zamanı `videoOffset` olarak saklanır (video içindeki `t` = test zamanı `videoOffset + t`).
  - Kamera S2 açılınca açılır, S2 kapanınca ya da uygulama arka plana geçince (kayıt yoksa) bırakılır, geri gelince yeniden açılır. İzin reddi S2'de açıklama + "Ayarları aç" ile gösterilir.
  - Her görev kaydedildiği için (O3) kamera tüm görevlerde Başlat koşuludur. Boş alan en uzun kayda (`CameraConfig.longestRecording` = 6 dk) yetmezse Başlat pasif; boş alan okunamazsa engellenmez.
  - Boş alan ve ayarlar sayfası için küçük bir yerel kanal (`edu.yildiz.cdtp/device`, `MainActivity.kt` / `AppDelegate.swift`); ek eklenti yok.
  - Kayıt başlamaz ya da kaydedilemezse test durmaz; S4'te uyarı şeridi çıkar (inceleme MD-5 Ö2).
  - Saat (inceleme MD-5 Ö1): sayaç, telemetri ve kare zamanları **aynı telefon saatini** kullanmaya devam eder; ayrı bir monoton saat bu zamanları birbirinden koparırdı. Test birkaç dakika sürdüğü için saat düzeltmesi riski kabul edildi.
- **Sonuç:** Video dosyası şimdilik eklentinin geçici klasöründe kalır; kalıcı yere taşıma ve mühürleme MD-11'de.

## ADR-011 ArUco takibi saf Dart ile (MD-8)
- **Bağlam:** İşaretçi algılama ve poz için OpenCV bağlaması (`opencv_dart`) yerel kütüphane indiriyor. CI'da (Linux, Flutter test) çalıştırmak ve doğrulamak zor; uygulama boyutunu da büyütüyor.
- **Karar:** `DICT_4X4_50` algılayıcı ve poz çözümü saf Dart (`lib/domain/vision/`):
  - **Algılama:** uyarlamalı eşik (integral görüntü) → karanlık bileşenler → dışbükey zarf → en büyük dörtgen → kenar normalinde yarım-yoğunluk geçişiyle alt-piksel kenarlar → 6×6 hücre çözümü → sözlük eşleşmesi (≤ 1 bit düzeltme, 4 dönme).
  - **Poz:** homografi ayrıştırması ve ardından yeniden izdüşüm hatası üzerinde Gauss–Newton.
  - **Zemin çerçevesi:** testin başındaki robot işaretçisinden kurulur. Yukarı yön, işaretçinin y ekseni; ileri yön, işaretçinin takıldığı yüze göre belirlenir (`MarkerFace`, ekip-talepleri M5; varsayılan ön yüz).
  - **İzleyici:** T0 (0,2 s medyan), T1 (1 s pencerede en büyük ikili uzaklık ≤ 0,03 m), T2, T9, T12.
  - **Arka plan:** analiz kalıcı bir isolate'te çalışır. İşçi meşgulken gelen kare atlanır, böylece analiz geride kalmaz. Robot bulunduktan sonra yalnız çevresindeki pencere taranır.
- **Doğrulama:**
  - **OpenCV fikstürleri:** `test/fixtures/aruco/` altındaki OpenCV ile üretilmiş görüntülerde köşe hatası < 0,5 px, konum hatası < 1 cm.
  - **Yapay hareket:** Dart'ta çizilen sahnelerde 1,0 m harekette hata < 5 cm.
  - **Gerçek video:** telefonla gerçek videoda doğrulama MD-15 kurulumuyla yapılacak.
- **Sonuç:**
  - Kamera iç parametreleri şimdilik varsayılan 65° yatay görüş açısından hesaplanıyor (`CameraConfig.defaultHorizontalFovDeg`). Cihaz değerleri ve 1 m doğrulaması MD-7'de gelecek.
  - Telefonda kare başına süre ölçülmedi. Isolate ve pencereleme ile 15 fps hedefleniyor; telefon denemesinde ölçülecek.
  - Kutu işaretçisi (6 cm) 2 m'de ~22 px olduğundan derinliği ±3–5 cm oynar. T9 yalnız 0,10/0,20 m'lik değişime baktığı için yeterli.

## ADR-012 Kalibrasyon (MD-7)
- **Bağlam:** Mesafe ve yön ölçümleri için işaretçi boyutu, kamera görüş açısı ve (G3/G4 için) istasyon noktası gerekiyor.
- **Karar:**
  - S3 dört adımdan oluşur: yerleştir → boyut → istasyon → 1 m doğrulama. Kamera bu ekranda kayıt yapmadan kare akışıyla (`startFrameStream`) çalışır.
  - **Görüş açısı:**
    - Android'de lens odak uzaklığı ve sensör boyutundan hesaplanır.
    - iOS'ta `activeFormat.videoFieldOfView` kullanılır.
    - Okunamazsa varsayılan 65° kullanılır.
    - Kameraya yatay hareketlerde mesafe görüş açısından neredeyse bağımsızdır. Kameraya doğru hareketlerde ise görüş açısı hatası mesafeye aynı oranda yansır; bunu 1 m doğrulaması gösterir.
  - **İstasyon noktası (T6):** robot istasyondayken son 0,5 s'nin medyanı alınır. İstasyon işaretçisinin konumu da saklanır. Test sırasında bu konum 5 cm'den fazla kayarsa S4'te "İstasyon ya da telefon kaydı" uyarısı çıkar.
  - **İşaretçi yüzü:** her zaman robotun **ön** yüzü (Sena, 02.12.2026). M5 cevabı farklı olursa kodda değişir.
  - **Saklama:** kalibrasyon cihazda `shared_preferences`'ta, ayrı anahtarlarla tutulur. JSON kullanılmaz; JSON yalnız robot adaptöründe bulunur.
- **Sonuç:** Uygulama yeniden açılınca son kalibrasyon yüklenir ve saati gösterilir; telefon yerinden oynatıldıysa kalibrasyon yenilenmelidir. İvmeölçerle telefonun hareket ettiğini algılama yerine istasyon işaretçisinin kayması kullanıldı; ek eklenti gerekmez.

## ADR-013 Değerlendirme motoru (MD-10)
- **Bağlam:** Geçti/Kaldı kararı `docs/task-criteria.md` v2.4'e göre verilmeli; jüri "Geçti" derken uygulama "Kaldı" dememeli.
- **Karar:**
  - Motor saf Dart'ta tek bir fonksiyondur: `evaluateTest(EvalInput)` (`lib/domain/evaluation/`). Girdisi:
    - Kamera örnekleri: T0 süzgecinden geçmiş zemin konumu, yön açısı, yükseklik, kutunun görülüp görülmediği.
    - Telemetri: telefona geliş zamanı, eğim, şarj, düşme durumu.
    - Şarj başlangıç olayları (telefon saatine çevrilmiş), izleyicinin T9 düşme anı, zemin koordinatında istasyon noktası ve S5 beyanı.
  - Çıktı: her kriter için ölçülen değer, eşik, kaynak, etiket ve sonuç; ayrıca karar, gerekçeler ve G4 adım zamanları. Karar yalnız [Ş]/[U] satırlarından çıkar; "ölçülemedi" Kaldı demektir.
  - Ölçüm sonu, otomatik bitiş kuralıyla (G2: ≥ 0,80 m'de 3 s durma; G3/G4: şarjdan sonra istasyonda durma, en geç +5 s) hesaplanır. MD-13 bu anı canlı olarak kullanacak; şimdilik test elle bitirilse de değerlendirme bu ana göre yapılır.
  - T10 kamera yedeği, telemetri boşluklarında (T11) işaretçinin ≥ 0,15 m alçalmasıdır. Boşluğu kamera da görmediyse sonuç "ölçülemedi" olur.
  - Kutu işaretçisi 2 s'den uzun görünmezse (ya da hiç görülmezse) S5 açılır. Beyan olmadan rapor üretilmez (`DeclarationRequired`). Kameranın gördüğü düşme beyandan önce gelir.
  - Değerlendirme yalnız kamera kare analiz ettiyse yapılır; aksi halde S6 açılmaz (kamera yoksa ölçecek veri de yoktur).
- **Sonuç:** S6 şimdilik karar, gerekçeler ve kriter tablosunu gösterir. Mühür, video ve paylaşım MD-11'de gelecek.

## ADR-014 Mühürlü test kaydı (MD-11)
- **Karar:** Kayıtlar ADR-004'e göre tutulur.
  - **Dosyalar:** her test `records/NNNN.json` dosyasına `{"body": …, "hash": SHA-256}` olarak yazılır. Video `records/NNNN.mp4` olarak kopyalanır.
  - **İçerik:** `body`, değerlendirmeyi (kriter satırları, karar, gerekçeler), olayları, telemetri günlüğünü, bağlantı kopmalarını, kayıt bilgisini, videonun SHA-256'sını ve önceki kaydın özetini (`prevHash`) içerir.
  - **Özet:** anahtarları sıralı ("kanonik") JSON üzerinden hesaplanır.
  - **Doğrulama:** `readAll` her kaydın kendi özetini, video özetini ve zincir bağlantısını yeniden hesaplar. Uyuşmazsa sonuç "Bütünlük bozuk" olur ve nedeni yazılır.
  - **Değiştirme:** uygulamada kayıt değiştiren bir API yoktur.
  - **Paketler:** `crypto` (SHA-256) ve `path_provider` (uygulama belgeler klasörü).
  - **JSON izni:** robot biçimi denetimi (md17 testi) `lib/data/record/record_codec.dart` dosyasına JSON için izin verir; bu dosya robotun haberleşme biçimi değildir.
  - **O3:** mühür üretilemezse kriter ✕ olur ve test asla "Geçti" yazılmaz.
- **Sonuç:** Video süresinin test süresiyle karşılaştırılması (MD-6 Ö13) ve dışa aktarma MD-12'de yapılacak.

## ADR-015 Demo modu (robot ve kamera olmadan deneme)
- **Bağlam:** Sena uygulamanın bütün ekranlarını robot ve kamera olmadan, iPhone simülatöründe de deneyebilmek istedi (04.12.2026). Simülatörde kamera yoktur. Sahte robot (`tools/mock_robot`) tek seferlik senaryolar oynatır ve kamerayla uyumlu değildir.
- **Karar:**
  - Bağlantı ayarlarına adres olarak `demo` (port herhangi, ör. 1) girilirse uygulama içi demo modu açılır. Gerçek bağlantı yolu değişmez.
  - `lib/demo/`: `DemoWorld` her görev için iki senaryo oynatır: biri geçer, biri kalır. Senaryolar G1 düşme, G2 ters yön, G3 geç şarj ve G4 kutu düşmesidir. Test dışında robot istasyonda durur, böylece kalibrasyonun istasyon adımı da yapılabilir.
  - `DemoRobotConnection`, sahte robotla aynı yer tutucu JSON'u uygulamanın içinde üretir: hello, 1 Hz telemetri, şarj olayları ve pong. Uygulama bu mesajları yine yalnız adaptörden okur. md17 denetimi bu dosyaya JSON için izin verir.
  - `DemoCameraService` 15 fps kare üretir ve sahnenin çizimini önizleme olarak gösterir. Videonun yerine küçük bir yer tutucu dosya kaydeder. Demo analizcisi görüntüyü işlemez, senaryodaki işaretçi konumlarını verir. İzleyici, otomatik bitiş, değerlendirme ve mühür gerçek koddur.
  - Ana panelde "Demo modu" kartı görünür. Kartın anahtarı açıksa sonraki test hatalı senaryoyla çalışır.
- **Sonuç:** Ekranlar ve akış her yerde denenebilir. Testler, her senaryonun gerçek motordan beklenen sonucu aldığını doğrular. ArUco tespiti demo modunda sınanmaz; onun için gerçek telefon ve basılı işaretçi gerekir.

## ADR-016 Robot bağlantısı: Bluetooth LE ve robot ekibinin GATT düzeni
- **Bağlam:** Sena (18.12.2026): Robotla bağlantı Bluetooth olacak, yalnız Bluetooth kullanılacak, tür BLE. Robot ekibi veri akışını bildirdi: Eldiven → ESP-NOW → robot ESP32 → BLE → telefon.
  - Servis `3c4a0001-8e6c-4a9f-9c48-7e83b16f4d20`.
  - Her değer ayrı bir karakteristikte, UTF-8 metin olarak gelir; ölçülmeyen değer `NA` olur.
  - Değerler değişince ve yaklaşık saniyede bir gönderilir; alanlar tek bir paket gibi birlikte gelmez.
  - iPhone klasik Bluetooth'u desteklemediği için BLE seçildi.
- **Karar:**
  - Kütüphane: `universal_ble` (BSD-3). `flutter_blue_plus` ticari kullanımda lisans istiyor; bu kütüphanede böyle bir sınır yok.
  - Robot, ayarlarda servis UUID'sine göre taranıp seçilir. Cihaz kimliği `ble://robot?id=…` olarak saklanır; varsayılan cihaz yoktur (ADR-008 sürüyor). Wi-Fi/WebSocket uygulamadan kaldırıldı.
  - GATT düzeni (UUID'ler, değer biçimi) robot ekibinin mesaj biçimidir ve tek adaptörde durur: `RobotGatt` ve `RobotAdapter`, `robot_protocol.dart` içinde. Bağlantı katmanı her değeri `gatt:<uuid>=<metin>` çerçevesi olarak adaptöre verir.
  - Adaptör alanları birleştirir:
    - `3c4a0008` (açılıştan beri geçen ms) her geldiğinde bir telemetri mesajı üretir. Bu tik 1 Hz ölçümüdür ve robot saatidir.
    - Telemetri mesajı diğer alanların son değerlerini taşır. 2 s'den eski bir değer taşınmaz.
    - Komut ve eldiven bağlantısı beklemeden ayrı mesaj olarak gelir.
    - Şarj 0→1 olunca şarj başlangıcı olayı üretilir.
  - Pil, eğim ve şarj boş (null) olabilir. Ekranda "Ölçülmüyor" yazar. Değerlendirmede eğimsiz mesajlar düşme için telemetri boşluğu sayılır; o aralıkta kamera yedeği (T10) devreye girer, kamera da görmediyse sonuç "ölçülemedi" olur.
  - Robotta yazma karakteristiği yok, bu yüzden ping gönderilmez. Saat eşlemesi yerine alma zamanları kullanılır; bu yedek önceden de vardı.
  - Şarj değeri için `1/0`, `TRUE/FALSE`, `CHARGING` kabul edilir. Robot ekibi kesin değeri verince adaptörde daraltılır.
  - Sahte robot (`tools/mock_robot`) aynı düzeni `bless` ile BLE çevre birimi olarak taklit eder. Demo robotu ve testler JSON yer tutucusunu kullanmaya devam eder; adaptör iki biçimi de çözer.
- **Sonuç:** Gerçek robot gelince yalnız eşleşme denenecek. Pilin yüzdesi, gerilim aralığı bilinmeden hesaplanamaz; o zamana kadar gerilim gösterilir.

## ADR-018 Robot küp: dört yüzde işaretçi
- **Bağlam:** Sena simülatörde denedi: robot arkasını dönünce tek ön işaretçi görünmüyor. Gerçek robotta da aynısı olur ve G4'te robot dönüyor. Seçenekler ekrana sunuldu; Sena (21.12.2026) **dört yüze işaretçi**yi seçti.
- **Karar:**
  - Robotun dört yüzünde işaretçi var (25.12.2026'dan beri 6 cm, ADR-019): ön 0, sağ 3, arka 4, sol 5. Hepsi dik ve aynı yükseklikte.
  - `RobotBody` (`lib/domain/vision/robot_body.dart`) analizörün çıktısında görünen yüz(ler)i tek bir robot pozuna çevirir. Bu poz ön işaretçinin diliyle yazılır: aynı eksenler, ön yüz merkezi. Yüzün robottaki yeri sabit bir dönüşümle bilinir. Konum, küp merkezi üzerinden ön yüze taşınır; yarım kenar varsayılan olarak 0,10 m (M6).
  - İki yüz birlikte görünürse (yaklaşık 45°), yüzlerin kameraya ne kadar dik baktığına göre ağırlıklı ortalama alınır. Böylece yönde sıçrama olmaz.
  - İzleyici, kalibrasyon ve değerlendirme değişmedi; hepsi `MarkerIds.robot` pozunu kullanıyor. Yalnız ön yüz görünürken sonuçlar eskisiyle aynı.
  - Simülatör robotu küp olarak çiziyor. Yazdırma dosyası `tools/markers/make_pdf.py` ile üretiliyor (6 işaretçi, gerçek boyut).
- **Sonuç:** Robot her yöne dönerken izleniyor ve dönüş yönü süreklilik bozulmadan hesaplanıyor. Simülatörde OpenCV ile doğrulandı: 0°–180° ve −90°'de her yüz aynı ön noktayı ±1 cm, yönü ±1° buluyor. Kutu işaretçisi tek yüzde; robot dönünce görünmeyebilir. Bu durumda O2 kuralı geçerli (2 s'den uzun görünmezse kullanıcıya sorulur).

## ADR-019 Bütün işaretçiler 6 cm
- **Bağlam:** Sena (25.12.2026) altı işaretçinin hepsinin 6 cm olmasını istedi; önceden robot ve istasyon 10 cm, kutu 6 cm idi.
- **Karar:**
  - `docs/cdtp-isaretciler.pdf` 2 sayfa: robotun dört yüzü, istasyon ve kutu; hepsi 6 cm.
  - `MarkerSizes` varsayılanı her işaretçi için 0,06 m. Kalibrasyonda girilen kenar uzunluğu bütün işaretçilere uygulanır (`MarkerSizes.uniform`).
  - Simülatör ve demo da 6 cm çizer. Eski 10 cm test sahneleri `test/support/marker_sizes.dart` ile boyutlarını açıkça verir.
- **Sonuç:** 6 cm işaretçi 2,5 m'de 720p görüntüde ~24 px olur. Bu, tespit için yeterli (alt sınır 12 px), ama mesafe ±3–5 cm oynar. Telefonun robota 1,5–2 m mesafede durması önerilir. Kayıtlı eski kalibrasyon 10 cm taşıyorsa yeniden kalibre edilmeli.

## ADR-020 Düşme testi hemen bitirir; kamera eğimi
- **Bağlam:** Sena (25.12.2026): Statik Denge'de düşme tam algılanmıyordu. Düşme yalnız test sonunda değerlendiriliyordu. Kamera yedeği yalnız telemetri boşluğunda ve işaretçi görünürken çalışıyordu; yere yatan robotun işaretçisi görünmediği için düşme kaçıyordu.
- **Karar:**
  - Her görevde düşme anında test biter, sonuç KALDI olur; ekranda "Robot düştü – test başarısız" yazar. G1'de 30 s'den sonraki düşme eskisi gibi yalnız bilgidir.
  - Kamera, robotun eğimini de ölçer (gövdenin yukarı ekseni ile başlangıçtaki yukarı yön arasındaki açı). Eğim ≥ 45° ya da işaretçi ≥ 0,15 m alçalmışsa ve bu art arda iki karede görülürse ya da hemen ardından işaretçi kaybolursa düşme sayılır.
  - Kamera denetimi telemetri gelirken de çalışır, çünkü ESP eğimi şu an `NA` gönderiyor.
- **Sonuç:** Tek karelik poz hatası düşme sayılmaz. Gerçek robotta yanlış alarm görülürse kare sayısı artırılabilir.
