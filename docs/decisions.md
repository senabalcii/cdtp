# Teknik Kararlar (ADR)

Her karar: bağlam, karar, sonuç. Yeni karar en alta eklenir.

## ADR-001 Uygulama çatısı: Flutter
- **Bağlam:** Uygulama hem Android hem iOS'ta çalışmalı (Sena'nın kararı, 23.11.2026). Kamera, video kaydı ve kare bazlı görüntü işleme gerekiyor.
- **Karar:** Flutter (stable kanal), Dart.
- **Sonuç:** Tek kod tabanı; `camera` paketiyle kare akışı; görüntü işleme için OpenCV bağlaması (`opencv_dart`) kullanılabilir. iOS derlemesi için Mac veya bulut derleme (Codemagic / EAS benzeri) gerekecek.

## ADR-002 Robot bağlantısı: Wi-Fi + WebSocket + JSON
- **Bağlam:** Haberleşme Wi-Fi olacak (Sena'nın kararı). 1 Hz telemetri, 2 s'den uzun kopmama şartı var.
- **Karar:** Uygulama Wi-Fi üzerinden robota istemci olarak bağlanır. **ADR-008 ile güncellendi:** bağlantı adresi ve mesaj biçimi uygulamada sabit değildir.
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
