# İnceleme: MD-6 Kamera kaydı ve kare akışı (PR #8)

- **İnceleyen:** Reviewer rolü (Developer'dan ayrı alt ajan)
- **İncelenen commit:** `d0b84bf` (`feature/MD-6-camera`)
- **Kapsam:** `app/lib/core/camera_config.dart`, `data/camera/*` (`camera_service.dart`, `plugin_camera_service.dart`), `data/device/device_services.dart`, `domain/camera/frame_log.dart`, `domain/task/test_task.dart` (kapı), `features/dashboard/*` (`camera_notice.dart`, `dashboard_screen.dart`), `features/test_run/*` (`camera_test_recorder.dart`, `live_test_screen.dart`, `test_session_controller.dart`), `app.dart`, `connection_screen.dart`, `task_catalog.dart`, `MainActivity.kt`, `AndroidManifest.xml`, `AppDelegate.swift`, `Info.plist`, `pubspec.yaml`, Developer testleri, ADR-010
- **Ölçüt:** `docs/backlog.md` MD-6 kabul kriterleri (K1–K4), ADR-009/010, inceleme MD-5 Ö1/Ö2, `camera` 0.11 / `camera_android_camerax` / `camera_avfoundation` kaynak kodu (izin hata kodları, `startVideoCapturing`), Flutter UIScene geçiş belgesi
- **Karar:** **Değişiklik gerekli** — 2 zorunlu bulgu (Z1: kayıt başladıktan sonraki hatalar kullanıcıya ulaşmıyor, MD-5 Ö2 yarım; Z2: Android'de izin reddi sonrası izin penceresi döngüsü). Mimari temiz, zaman damgası ve depolama kapısı doğru, büyük yazıda taşma yok; 12 öneri. Ayrıntılı test sonucu: `docs/test-reports/MD-6.md`.

## Kontrol listesi

| # | Madde | Sonuç |
|---|---|---|
| a | Kapsam | Yalnız MD-6. Kayıt dosyasının kalıcı yere taşınması ve mühürlenmesi MD-11'e bırakılmış (ADR-010 "Sonuç"), ArUco işleme MD-8'e (`CameraTestRecorder.onFrame` yalnız kanca). Uygun. |
| b | Kabul kriterleri ↔ kod | **K1** `PluginCameraService._open` izin hatasını `denied`'a çeviriyor; `CameraNotice` açıklama + "Ayarları aç" (`DeviceServices.openAppSettings`), kapı `cameraDenied`. **K2** `ResolutionPreset.high`, `enableAudio: false`, `startVideoRecording(onAvailable:)` — video ve kareler tek oturumda. **K3** `FrameLog` (saf Dart) + `videoOffset`. **K4** `CameraConfig.longestRecording` = 6 dk, `minFreeBytes` kapısı. K2'deki "en az 720p" ve "≥ 15 fps" çalışma anında hiç denetlenmiyor (Ö3) — yalnız manuel planla doğrulanabilir. |
| c | Şartname eşikleri | Kamera eşikleri `CameraConfig`'te; 6 dk `SpecConfig.integratedTimeout` (300 s) + `chargeStartWithin` (5 s) + 55 s pay. `longestRecording` sabit, pay türetilmiş — ters olmalı (Ö10). |
| d | Değiştirilemez kayıt | `RecordingResult` değişmez; video geçici klasörde, MD-11'de mühürlenecek (kabul). Kayıt kesilirse sonuç hiç oluşmuyor ve bu sessiz (Z1). |
| e | Hata durumları | İzin reddi: kart + ayarlar (K1) ✓; Android'de pencere döngüsü (Z2). Kamera açılamadı: "Tekrar dene" ✓. Depolama yetersiz: Başlat pasif + gereken MB ✓; okunamazsa engellemiyor (ADR-010, makul). Kayıt **başlamazsa** S4'te uyarı ✓ (MD-5 Ö2'nin yarısı). Kayıt **kaydedilemez** ya da **test sırasında kesilirse** kullanıcı bilmiyor (Z1). |
| f | Yaşam döngüsü | Kayıt yokken arka planda kamera bırakılıyor, dönünce açılıyor ✓; kayıt sürerken dokunulmuyor ✓; S2 kapanınca `removeObserver`/`removeListener`/`close` ✓. Açılış sürerken kapatma yarışı (Ö1), kayıt sürerken `close` (Ö12), arka plan sonrası video zaman çizelgesi (Ö4). |
| g | Zaman damgası | `TestRun.startedAt` basma anında, kayıt ondan sonra; kareler ve sayaç aynı saat (`clock.now()`); `videoOffset` = kaydın gerçekten başladığı an. `camera_android_camerax` `startVideoCapturing` ilk kare yazılana kadar bekliyor (`_waitForRecordingToStart`), yani `onStarted` ilk video karesinden hemen sonra — ofset hatası birkaç on ms, ±2 s'nin çok altında. Kare zamanı Dart'a varış zamanı (`CameraImage`'da sensör zaman damgası yok) — kabul. |
| h | MD-5 Ö1 kararı | **Kabul.** Sayaç, telemetri ve kare zamanlarının aynı saatten gelmesi K3 için monoton ama ayrı bir saatten daha değerli; birkaç dakikalık testte NTP düzeltmesi nadir ve genelde ms düzeyinde. Tester testi kare zamanı = sayaç olduğunu doğruladı. MD-11'de kayda `elapsed` bitişte yazılırsa risk daha da azalır (öneri değil, not). |
| i | Başlatma gecikmesi | Kare akışı ile birlikte CameraX `VideoCapture` kullanımını Başlat'ta bağlıyor; oturum yeniden yapılanıyor, önizleme kısa donabilir (≈ 0,3–1,5 s, cihaza göre). Gecikme `videoOffset`'e doğru yazılıyor (Tester: 420 ms gecikme → ofset 420 ms). G1'in ilk saniyesi videoda eksik olabilir; manuel planda ölçülecek (adım 7). |
| j | Mimari | `CameraService` arayüzü + sahte, saf `FrameLog`, kapı tek fonksiyonda (`startBlockFor`), UI'da iş mantığı yok. ADR-006 (`material_ui`) uyuluyor. `PluginCameraService` CI'da hiç çalışmıyor; mantığı (yarışlar) bu yüzden test dışı kalıyor (Ö1). |
| k | Yerel kod | **Android** `MainActivity.kt`: `configureFlutterEngine` + `MethodChannel` doğru; `StatFs.availableBytes` (API 18+) `Long` → Dart `int` ✓; `filesDir` ile kameranın yazdığı `cacheDir` aynı bölüm ✓. `FLAG_ACTIVITY_NEW_TASK` gereksiz (Ö9). Manifest: `CAMERA` + `uses-feature camera required=true` ✓ (mikrofon izni yok, doğru). **iOS** `AppDelegate.swift`: `FlutterImplicitEngineDelegate` + `didInitializeImplicitFlutterEngine` içinde kanal kurmak doğru yer; `pluginRegistry.registrar(forPlugin:)` isteğe bağlı döner, `messenger()` Swift'te doğru çağrı — derlenir ve çalışır. Ancak Flutter UIScene belgesi kanallar için `engineBridge.applicationRegistrar.messenger()` gösteriyor (Ö8). `volumeAvailableCapacityForImportantUsage` (Int64) → `NSNumber` ✓, `openSettingsURLString` ✓. `Info.plist`'te `NSCameraUsageDescription` ✓. |
| l | Büyük yazı / küçük ekran | Tester: 320×568, 2,0× yazı, açık + koyu, gerçek Roboto: S2 kamera kartı (izin yok / açılamadı), depolama nedeni, S4 kayıt uyarı şeridi — **taşma yok**, düğmeler ekran içinde, kart düğmesi ≥ 48 dp. |
| m | Erişilebilirlik | Kart düğmesi etiketli, dokunma hedefi kurallarına uyuyor; S4 kayıt şeridi `liveRegion` ✓. Kamera kartı duyurulmuyor (Ö7). Kayıt başlamadığında da kırmızı "KAYIT" yazıyor (Ö5). |
| n | Sızıntı | Dinleyiciler ve gözlemci S2 `dispose`'da kaldırılıyor; `CameraTestRecorder`/`TestSessionController` `_disposed` korumalı; `PluginCameraService.dispose` denetleyiciyi bırakıyor. Açılış yarışında S1'de kamera açık kalabilir (Ö1). |
| o | Testler | Developer testleri anlamlı (kapı, izin, yeniden deneme, depolama, ofset, kare zamanları, arka plan). Eksikti: kaydetme hatası / kesilme, izin reddinde yaşam döngüsü, sınır değer (tam `minFreeBytes`), 6 dk, büyük yazı — Tester ekledi. |
| p | Güvenlik | Ses kaydı yok; yeni ağ girdisi yok. Yerel kanal yalnız iki sabit yöntem. |

## Zorunlu bulgular

**Z1 — Kayıt başladıktan sonraki hatalar kullanıcıya ulaşmıyor (MD-5 Ö2 yarım kaldı)**
(`live_test_screen.dart:87-89`, `test_session_controller.dart:82-84`, `camera_test_recorder.dart:72-74`, `plugin_camera_service.dart:124-133`, `dashboard_screen.dart:178-184`)
1. "Testi Bitir" `session.finish()` sonrası S4'ü **hemen** kapatıyor; `recorder.stop` hatası (`'Video kaydı kaydedilemedi'`) ancak S4 kapandıktan sonra `recordingError`'a yazılıyor ve S2 bunu göstermiyor — S2'de yalnız "Test bitti · …" bildirimi çıkıyor.
2. Kayıt test sırasında platformca kesilirse (depolama doldu, kamera başka uygulamaya geçti, sistem durdurdu) `isRecording` yanlış olur ve `CameraTestRecorder.stop` **sessizce** döner: ne hata ne sonuç. `PluginCameraService` `CameraController`'ın hata/`isRecordingVideo` değişimini dinlemiyor, bu yüzden S4'te de şerit çıkmıyor.
Sonuç: test videosuz biter ve kullanıcı bunu bilmez (Ö4-4 kanıtı). ADR-010 "kaydedilemezse … uyarı şeridi çıkar" diyor.
**Düzeltme:** (a) `CameraTestRecorder.stop`: `_log != null && !camera.isRecording && _result == null` ise `StateError('Kayıt test sırasında kesildi')` fırlat. (b) `PluginCameraService` `controller.addListener` ile `value.errorDescription`/`isRecordingVideo == false` (kayıt sürerken) durumunu yakalayıp `errorText` + `changed()` ile bildirsin; `TestSessionController` (ya da `CameraTestRecorder`) bunu `recordingError`'a çevirsin → S4 şeridi test sırasında çıksın. (c) S2'ye dönüşte `session.recordingError` doluysa bildirim yerine kalıcı bir uyarı (ya da en az uyarı renkli SnackBar: "Video kaydedilemedi: …") gösterilsin; `stop` sonucu beklenip sonra gösterilmeli (`finish` sonrası `await` edilen bir `Future` ya da `recordingError` dinlemesi). Tester'ın `md6_lifecycle_test.dart` iki atlanmış testi (`skip`) bu davranışı bekliyor.

**Z2 — Android'de izin reddedilince izin penceresi hemen yeniden açılıyor**
(`dashboard_screen.dart:122-124`)
`camera_android_camerax` her `CameraController.initialize()`'da izin yoksa `ActivityCompat.requestPermissions` çağırıyor (`CameraPermissionsManager`). Sistem izin penceresi açılınca etkinlik `inactive`, kapanınca `resumed` olur; `didChangeAppLifecycleState(resumed)` durum ne olursa olsun `cam.open()` çağırıyor → "Reddet"e basar basmaz pencere yeniden açılıyor. Android 11+'da ikinci retten sonra sistem kalıcı ret sayıp pencereyi bıraktığı için kullanıcı pencereyi **iki kez** görür; Android 10 ve öncesinde "Bir daha sorma" işaretlenene kadar **döngü** sürer. K1 "reddedilirse açıklama ve ayarlara yönlendirme gösterilir" — kart ancak döngü bitince görünür. (iOS etkilenmez: izin bir kez sorulur.)
**Düzeltme:** `resumed`'da `open()`'ı yalnız (i) kamera yaşam döngüsü yüzünden kapatılmışsa (`status == idle`) ya da (ii) kullanıcı "Ayarları aç"a basıp döndüyse (`_awaitingSettings` bayrağı) çağırın; `denied` iken başka durumda yeniden açmayın. Kullanıcı ayarlara kendi gittiyse diye kartta ikinci bir "Tekrar dene" düğmesi eklenebilir. Tester'ın `md6_permission_test.dart` "K1 refused permission is not asked again on every return" testi (`skip`) bunu bekliyor; gerçek telefonda manuel plan adım 2.

## Öneriler

**Ö1 — Açılış sürerken kapatma yarışı** (`plugin_camera_service.dart:39-66, 89-101`)
`close()` bekleyen bir `_open()`'ı iptal etmiyor: S2'den hızlı çıkılırsa ya da açılırken arka plana gidilirse `initialize` bitince `_controller` atanıp durum `ready` olur; kamera S1'de (yeşil gizlilik noktasıyla) açık kalır. Öneri: `_generation` sayacı; `close()` artırsın, `_open` `initialize` sonrası sayaç değiştiyse yeni denetleyiciyi `dispose` edip `idle`'da kalsın.

**Ö2 — Ham istisna metni kullanıcıya gidiyor** (`test_session_controller.dart:93-95`)
`CameraException` için `toString()` → "Video kaydı başlamadı: CameraException(videoRecordingFailed, …)". `CameraException.description` ya da sabit Türkçe metin + kod kullanılmalı.

**Ö3 — 720p ve ≥ 15 fps çalışma anında denetlenmiyor** (`camera_config.dart:18, 21`; `plugin_camera_service.dart:36`)
`minVideoHeight` ve `minAnalysisFps` hiçbir yerde kullanılmıyor. CameraX `ResolutionPreset.high` için `FallbackStrategy.lowerQualityOrHigherThan(HD)` kullanıyor: HD desteklenmezse **sessizce 480p'ye** iner. `videoSize` aslında önizleme boyutu, video boyutu değil. Öneri: S4'te `FrameLog.recentFps < minAnalysisFps` olunca uyarı; `RecordingResult`'a gerçek video çözünürlüğü (dosyadan ya da `recordingStats`) ve ortalama fps yazılsın, eşiğin altındaysa raporda işaretlensin (MD-11).

**Ö4 — Arka plana gidip dönülünce video zaman çizelgesi** (`dashboard_screen.dart:125-131`, `frame_log.dart:46-48`)
Kayıt sürerken arka plana geçilirse CameraX/AVFoundation kareleri keser, kalıcı kayıt (`enablePersistentRecording: true`, varsayılan) devam eder; arada geçen süre videoda boşluk olarak kalmayabilir (zaman sıkışır). O zaman "video `t` = test `videoOffset + t`" eşlemesi bozulur. Öneri: `inactive/paused` ↔ `resumed` aralıklarını `FrameLog`'a yazıp sonuçta işaretlemek ve S4'te "Kayıt kesintiye uğradı" uyarısı; manuel plan adım 8 ile doğrulanmalı.

**Ö5 — "KAYIT" etiketi kayıt yokken de kırmızı** (`live_test_screen.dart:118-127`)
Kayıt başlamadıysa ya da kesildiyse satır yine "● KAYIT" diyor; şeritle çelişiyor. `camera.isRecording` / `recordingError`'a göre "KAYIT YOK" (gri) gösterilebilir.

**Ö6 — Kareler UI izoleyinde** (`plugin_camera_service.dart:124-132`)
Her 720p `CameraImage` (YUV ≈ 1,4 MB) saniyede 30 kez ana izoleye geliyor. MD-8'de işleme ayrı izoleye taşınmalı ya da kare seyreltilmeli; manuel planda sayaç akıcılığı ve fps ölçülecek (adım 4).

**Ö7 — Kamera kartı ekran okuyucuya duyurulmuyor** (`camera_notice.dart:33-36`)
Kart sonradan beliriyor; `Semantics(liveRegion: true)` ile sarılırsa izin reddi duyurulur.

**Ö8 — iOS kanalı belgedeki yolla kurulmalı** (`AppDelegate.swift:16-18`)
`pluginRegistry.registrar(forPlugin: "CdtpDevice")` çalışır ama Flutter UIScene geçiş belgesi uygulama kanalları için `engineBridge.applicationRegistrar.messenger()` öneriyor; `if let` başarısız olursa kanal sessizce kurulmaz (depolama okunamaz → kapı açık). Belgedeki yola geçilmesi önerilir.

**Ö9 — `FLAG_ACTIVITY_NEW_TASK` gereksiz** (`MainActivity.kt:26`)
Etkinlikten başlatırken gerekmez; ayarlar ayrı görevde açılır, bazı cihazlarda geri tuşu uygulamaya dönmeyebilir. Bayrak kaldırılabilir.

**Ö10 — 6 dk sabit, pay türetilmiş** (`camera_config.dart:9-15`)
`SpecConfig.integratedTimeout` değişirse `longestRecording` izlemez (yalnız test yakalar). Pay (`recordingMargin = 55 s`) sabit, `longestRecording = integratedTimeout + chargeStartWithin + recordingMargin` türetilmiş olmalı.

**Ö11 — Başlat ile kayıt başlangıcı arasında arka plana geçiş** (`plugin_camera_service.dart:124-136`, `dashboard_screen.dart:125-131`)
`_recording` ancak `startVideoRecording` döndükten sonra (CameraX'te ilk kare yazılınca) `true` oluyor; bu aralıkta `inactive` gelirse `close()` denetleyiciyi kayıt başlarken bırakır. Nadir; `_recording`'i (ya da "başlıyor" durumunu) çağrıdan önce işaretlemek yeterli.

**Ö12 — Kayıt sürerken `close()` dosyayı bitirmiyor** (`plugin_camera_service.dart:89-101`)
`_recording = false` yapıp `stopVideoRecording` çağırmadan `dispose` ediyor; dosya yarım kalabilir. Önce `try { await controller.stopVideoRecording(); }` denenmeli.

## Developer yanıtı
_(Developer doldurur.)_

## Developer yanıtı
- **Z1 giderildi:**
  - Kayıt test sırasında kesilirse (`isRecording` düşer, eklenti hatası) `CameraTestRecorder` bunu `RecorderFailures.onFailure` ile oturuma bildirir; S4'te "Video kaydı kesildi" şeridi çıkar.
  - `stop` kesilen kayıtta hata verir.
  - S2 testten sonra `TestSessionController.lastStop`'u bekler; video yoksa kapatılabilir kalıcı bir uyarı kartı gösterir (`videoWarning`).
  - Eklentide `CameraController` dinleyicisi eklendi.
- **Z2 giderildi:**
  - Kamera yalnız `hidden`/`paused` durumunda bırakılır.
  - `resumed` olunca kamera yalnız gerçek bir arka plan süresinden sonra ya da "Ayarları aç"tan dönülünce yeniden açılır. İzin penceresinin yol açtığı `inactive → resumed` artık kamerayı yeniden açmıyor.
  - Reddedilen izin kartına ayrıca "Tekrar dene" eklendi.
- **Ö1** `close` sırasında süren `open` artık nesil sayacıyla iptal ediliyor.
- **Ö2** Ham istisna metni gösterilmiyor ("beklenmeyen kamera hatası").
- **Ö3** Kamera 720p'nin altında açılırsa S2'de uyarı gösteriliyor. `minAnalysisFps` MD-8'de kullanılacak.
- **Ö5** Kayıt yokken "KAYIT YOK" gösteriliyor.
- **Ö7** Kamera kartı `liveRegion` oldu.
- **Ö8** iOS'ta `applicationRegistrar` kullanılıyor.
- **Ö9** Bayrak kaldırıldı.
- **Ö10** `longestRecording` artık `SpecConfig`'ten türetiliyor.
- **Ö11** Kayıt başlarken kamera kapanırsa başlatma hata veriyor.
- **Ö12** `close` önce kaydı bitiriyor.
- **Ertelenenler:**
  - Ö4 (arka plandaki duraklama aralıkları) MD-11'de kayda yazılacak.
  - Ö6 (kareleri UI dışında işleme) MD-8'de arka plan isolate'i ile yapılacak.
