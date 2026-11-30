# İnceleme: MD-5 Görev seçimi ve test akışı (PR #7)

- **İnceleyen:** Reviewer rolü (Developer'dan ayrı alt ajan)
- **İncelenen commit:** `cf0c074` (`feature/MD-5-task-flow`)
- **Kapsam:** `app/lib/domain/task/test_task.dart`, `app/lib/core/spec_config.dart`, `app/lib/core/format.dart`, `app/lib/features/tasks/*` (`task_catalog.dart`, `task_criteria_screen.dart`, `test_setup_controller.dart`), `app/lib/features/test_run/*` (`hold_to_finish_button.dart`, `live_test_screen.dart`, `test_recorder.dart`, `test_session_controller.dart`), `app/lib/features/dashboard/dashboard_screen.dart`, `task_selection.dart`, `connection_screen.dart` (yalnız `formatDecimal` taşıması), Developer testleri, ADR-009
- **Ölçüt:** `docs/backlog.md` MD-5 kabul kriterleri, `docs/design/screens/s2-dashboard.md`, `s2b-task-criteria.md`, `s4-live-test.md`, `docs/task-criteria.md` v2.4, ADR-006/007/009, `SpecConfig`
- **Karar:** **Değişiklik gerekli** — 1 zorunlu bulgu (Z1: S4'te ekran açık tutulmuyor; küçük düzeltme). Akış, başlatma kapısı, sayaç ve basılı tutma koruması doğru ve iyi test edilmiş; 13 öneri. Bağımsız kabul testlerinde (`app/test/acceptance/md5_*`) gerçek bir ürün hatası çıkmadı; ayrıntı `docs/test-reports/MD-5.md`.

## Kontrol listesi

| # | Madde | Sonuç |
|---|---|---|
| a | Kapsam | Yalnız MD-5. Kamera (MD-6), kalibrasyon (MD-7), canlı kriterler (MD-10) ve otomatik bitiş (MD-13) arayüz/yer tutucu olarak bırakılmış (ADR-009). `formatDecimal`'in `core/format.dart`'a taşınması küçük ve gerekçeli (Ö12). |
| b | Kabul kriterleri ↔ kod | K1 `task_catalog.dart` `passSummary` + `_TaskCard`; K2 `startBlockFor` (`test_task.dart:188-210`) + `StartButton`; K3 `TestSessionController.start` (`test_session_controller.dart:47-55`: önce zaman damgası, sonra `recorder.start(run)`); K4 `formatElapsed` + 100 ms `Timer.periodic` + `_StatusLine` + kamera yer tutucusu; K5 `HoldToFinishButton` (1 s, `SpecConfig.finishHoldDuration`) + `PopScope(canPop: false)`; K6 `DirectionSelector` + `TestRun.direction` (varsayılan yok); K7 `TaskCriteriaScreen` (metinler `SpecConfig`'ten üretiliyor); K8 `needsCalibration`/`needsStation`. K3 "kamera kaydı başlar" ve K4 "kamera önizlemesi" bu PR'da yalnız arayüz/yer tutucu — MD-6'ya bağlı olduğu backlog'da yazılı (bağımlılık: MD-6), kabul edildi. |
| c | Şartname eşikleri | Yeni eşiklerin hepsi `SpecConfig`'te (`spec_config.dart:39-90`), değerleri `task-criteria.md` v2.4 ile birebir (Tester `md5_criteria_test` ile tek tek doğruladı). Ekran metinlerinde sayı yazılı değil; tek istisna "yaklaşık 1 m" (Ö10). `task-criteria.md`'deki bazı [U] eşikleri henüz `SpecConfig`'te yok (Ö9). |
| d | Değiştirilemez kayıt | `TestRun` değişmez; `finish` yeni nesne döndürüyor, iki kez bitirmek ilk bitişi koruyor (`test_task.dart:249-257`). Kayıt mühürleme MD-11'de. |
| e | Hata durumları | Test sırasında bağlantı kopması: kırmızı şerit "Robot bağlantısı koptu – kayıt sürüyor", sayaç durmuyor, "Testi Bitir" çalışıyor; şerit yeniden bağlanmada da "Koptu" sürdükçe kalıyor (`LinkMonitor.statusAt` yeniden bağlanmada sıfırlanmıyor). Kayıt başlatma hatası sessizce yutuluyor (Ö2). Çift dokunuşta ikinci test açılmıyor (Tester 40 ms arayla doğruladı). |
| f | Zamanlayıcılar | Sayaç `finish` ve `dispose`'da iptal ediliyor; S2 kapanırsa oturum da kapanıyor; `_notify` dispose sonrası bildirim yapmıyor. Sızıntı yok (Tester: bitişten sonra bildirim yok, dispose sonrası bekleyen zamanlayıcı yok). |
| g | Mimari | Saf Dart alan katmanı (`test_task.dart`, Flutter yok, saat dışarıdan). UI'da iş mantığı yok; kapı tek fonksiyonda. ADR-006'ya uygun (`material_ui`). |
| h | Büyük yazı / küçük ekran | S2 (4 durum), S2b (4 sekme), S4 (G2 başlığı + eğim uyarısı + kopma şeridi): 320×568, 2,0× yazı, açık + koyu, gerçek Roboto ile baştan sona kaydırıldı — **taşma yok**, Başlat/Bitir ekran içinde. S4 sayacı 1,0× yazıda tam 56 sp; 2,0×'te `FittedBox` küçültse de ≥ 56 sp. S4 durum satırında 2,0× yazıda değerler kelime ortasından bölünebilir (Ö8). |
| i | Erişilebilirlik | Görev kartları `selected` + `inMutuallyExclusiveGroup`; "Testi Bitir" etiketli ("… 1 saniye basılı tutun"), ekran okuyucuda uzun basma eylemiyle bitiyor, düz dokunma eylemi yok (doğru). 48 dp dokunma hedefi ve etiket kuralları S2, S2b, S4'te geçiyor. Kopma şeridi ekran okuyucuya duyurulmuyor (Ö7). |
| j | Testler | Developer testleri anlamlı: kapı sırası, sayaç kesmesi, kısa basma/tam basma, yön, S2b, oturum denetleyicisi. Eksikti: büyük yazı, gerçek font, ekran okuyucu eylemi, kopma sonrası bitirme, çift dokunuş — Tester ekledi. |
| k | Güvenlik | Yeni ağ girdisi ya da izin yok. |

## Zorunlu bulgular

**Z1 — S4'te ekran açık tutulmuyor (wakelock yok)** (`app/lib/features/test_run/live_test_screen.dart:19-45`)
Tasarım S4 "Durumlar": "Ekran test boyunca kapanmaz (wakelock)". Kodda ya da `pubspec.yaml`'da karşılığı yok ve başka bir backlog maddesine de atanmamış. Telefonların varsayılan ekran zaman aşımı çoğunlukla 30 s–1 dk; test sırasında ekrana dokunulmadığı için G1 (32 s), G2 (60 s'ye kadar), G3 (60 s'ye kadar) ve G4 (300 s'ye kadar) sırasında ekran kararır. Sonuç: K4 "Test sırasında geçen süre sayacı … görünür" gerçek telefonda sağlanmaz; jüri sayacı ve kopma şeridini göremez; MD-6 geldiğinde de ekran kapanınca kamera önizlemesi/kaydı Android'de durabilir (Ö4-4 kanıtı). Bu, widget testlerinde görünmez (manuel plan adım 6).
**Düzeltme:** `wakelock_plus` paketi, küçük bir arayüzün (`ScreenAwake { enable(); disable(); }`) arkasında; `LiveTestScreen`'i `StatefulWidget` yapıp `initState`'te `enable`, `dispose`'da `disable`; varsayılanı gerçek uygulama, testlerde sahte. Bir widget testi: S4 açılınca `enable`, test bitince `disable` çağrılıyor. (Ya da PO Sena'yla birlikte bunu açıkça MD-6'ya taşır ve S4 tasarımına not düşer; o durumda MD-5 bu bulgu olmadan geçer.)

## Öneriler

**Ö1 — Sayaç duvar saatine bağlı** (`test_session_controller.dart:16, 34`; `test_task.dart:243-246`)
Geçen süre `clock.now()` farkıyla hesaplanıyor. Test sırasında telefon saati ağdan düzeltilirse (NTP/operatör saati) sayaç sıçrar; şartname ±2 s istiyor. Öneri: başlangıç **zaman damgası** için `DateTime` kalsın, **geçen süre** için `Stopwatch` (monoton) kullanılsın; `TestRun`'a `elapsed`'i bitişte yazmak yeterli.

**Ö2 — Kayıt başlatma/durdurma hataları sessizce yutuluyor** (`test_session_controller.dart:55, 73`)
`catchError((Object _) {})`: MD-6'da kamera açılamazsa test kanıtsız sürer ve kullanıcı bunu bilmez (Ö4-4). Bugün `NoTestRecorder` olduğu için etkisiz; ama ADR-009 "MD-6 yalnız arayüzü doldurur, akış değişmez" diyor — bu haliyle akışın değişmesi gerekecek. Öneri: hatayı denetleyicide bir durum alanına (`recordingError`) yazıp S4'te kırmızı şerit göstermek; MD-6 incelemesinde zorunlu olacak.

**Ö3 — Sonuç bildirimi "Testi Başlat"ı 4 s örtüyor** (`dashboard_screen.dart:83-87`)
`SnackBar` S2'nin altındaki sabit Başlat düğmesinin üstüne çıkıyor; arka arkaya deneme yapılırken (final provası, 4 tekrar) 4 s boyunca dokunuş bildirime gidiyor. Öneri: `behavior: SnackBarBehavior.floating` ve düğme yüksekliği kadar `margin`, ya da sonucu S2'de kalıcı küçük bir satırda göstermek (S5 gelene kadar).

**Ö4 — Beklenen yön bir sonraki G2 testine taşınıyor** (`test_setup_controller.dart:27`)
ADR-009 "G2'de yön için varsayılan yok; yanlış bir varsayılan testi sessizce bozabilirdi" diyor, ama önceki testte seçilen yön sonraki testte seçili kalıyor (fiilen varsayılan). Ö1-2 (İleri) ardından Ö1-3 (Geri) denenirken unutulursa test yanlış yönle değerlendirilir. Öneri: G2 testi bitince `setDirection(null)`; ya da Sena'ya sorulsun.

**Ö5 — Kurulum durumu S2 kapanınca kayboluyor** (`dashboard_screen.dart:45-46`)
`TestSetupController` S2 içinde yaratılıyor; S1'e dönüp gelince görev seçimi ve (MD-7'de) kalibrasyon durumu sıfırlanır. MD-7 öncesinde denetleyiciyi S1/uygulama düzeyine taşımak iyi olur.

**Ö6 — `TestRun` yön kuralı yalnız `assert`'te** (`test_task.dart:95`)
Release derlemesinde G2 yönsüz ya da G1 yönlü bir `TestRun` oluşabilir; `TestSessionController.start` de G2'de `direction == null`'ı reddetmiyor. Kapı bunu bugün engelliyor; yine de `ArgumentError` ile korumak kaydın (MD-11) bütünlüğü için daha sağlam.

**Ö7 — Kopma şeridi ekran okuyucuya duyurulmuyor** (`live_test_screen.dart:88-106`)
Şeride `Semantics(liveRegion: true)` eklenirse TalkBack/VoiceOver kopmayı okur.

**Ö8 — S4 durum satırı 2,0× yazıda kelime ortasından bölünüyor** (`live_test_screen.dart` `_StatusLine`, üç eşit `Expanded`, 22 sp)
Taşma yok ama 320 dp'de "Bağlantı", "-12,3°" gibi değerler ~96 dp sütuna sığmayıp harf harf bölünebilir. Öneri: değerleri `FittedBox(fit: BoxFit.scaleDown)` ile sarmak ya da büyük yazıda satırı `Wrap`'e çevirmek. Gerçek telefonda manuel planın 5. adımıyla bakılmalı.

**Ö9 — `task-criteria.md`'deki bazı [U] eşikleri `SpecConfig`'te yok** (`spec_config.dart:39-90`)
ADR-009 "task-criteria.md eşikleri SpecConfig'e eklendi" diyor; eksikler: T0 medyan filtre 0,2 s ve sıçrama 0,3 s, T9 uyarı 0,10 m, T10 kamera yedeği 0,15 m, kutu belirsizliği 2 s. MD-5 bunları göstermediği için zorunlu değil; ADR'yi "kullanılanlar eklendi" diye düzeltmek ya da MD-8/MD-10'da eklemek.

**Ö10 — "yaklaşık 1 m" metinde sabit** (`task_catalog.dart:158`)
Şartnamenin kelimesi olarak kabul edilebilir; tam uyum için `(minDistanceM + maxDistanceM) / 2`'den üretilebilir.

**Ö11 — S2b'deki bitiş/zaman aşımı metinleri henüz uygulanmıyor** (`task_catalog.dart:133-145, 184, 225, 263`)
S2b "Kayıt 32 s'de biter", "60 s içinde bitmezse Kaldı" diyor; ama otomatik bitiş (MD-13) ve değerlendirme (MD-10) gelene kadar test yalnız "Testi Bitir" ile biter. Kullanıcı 32 s'de kaydın durmasını bekleyebilir. Öneri: MD-13'e kadar S2b'de küçük bir "otomatik bitiş henüz yok" notu ya da manuel plana uyarı (planın 4. adımında yazıldı).

**Ö12 — `connection_screen.dart` `formatDecimal`'i yeniden dışa aktarıyor** (`connection_screen.dart:10`)
Eski içe aktarmaları kırmamak için konmuş; kullananlar `core/format.dart`'ı doğrudan içe aktarıp `export` kaldırılabilir.

**Ö13 — Basılı tutma ayrıntıları** (`hold_to_finish_button.dart:39-50, 61-63`)
(a) Etiketteki saniye `toStringAsFixed(0)` — süre 1,5 s yapılırsa "2 saniye" yazar; `formatSeconds` kullanılmalı. (b) İki parmakla basılırken biri kalkınca çubuk sıfırlanıyor; sorun değil ama `_activePointer` ile yalnız ilk parmak izlenebilir. (c) Tamamlanma 1,0 s'yi **aştıktan** sonraki ilk karede (≈ +16 ms) oluyor; doğru.

**Belge notu (PO):** `docs/task-criteria.md` G3 tablosunda varış için "P_son'a ≤ 0,03 m" yazıyor; T7 ve `SpecConfig.arrivalRadiusM` 0,01 m. Tablo satırı 0,01 m olarak düzeltilmeli.

## Developer yanıtı
_(Developer doldurur.)_

## Developer yanıtı
- **Z1 giderildi:** `wakelock_plus` + `ScreenAwake` arayüzü (`features/test_run/screen_awake.dart`); S4 açılınca ekran açık tutulur, kapanınca bırakılır. Widget testinde sahte `ScreenAwake` ile açma/kapama doğrulanıyor.
- **Ö3** yüzen SnackBar · **Ö4** G2 yönü test başlayınca sıfırlanıyor · **Ö6** `ArgumentError` · **Ö7** kopma şeridi `liveRegion` · **Ö8** durum değerleri `FittedBox` · **Ö10** "yaklaşık 1 m" yerine `SpecConfig` aralığı · **Ö12** yeniden dışa aktarma kaldırıldı · **Ö13** `formatSeconds` + çoklu dokunuşta çubuk sıfırlanmıyor.
- PO notu: `task-criteria.md` G3 tablosundaki 0,03 m → 0,01 m düzeltildi (T7 ile aynı).
- **Ertelenenler:** Ö1 (monoton saat) ve Ö2 (kayıt hatası durumu) MD-6'da kamera kaydıyla birlikte; Ö5 (kurulum durumunun uygulama düzeyine taşınması) MD-7'de kalibrasyonla; Ö9 eşikler MD-8/MD-10'da (ADR-009 metni düzeltildi); Ö11 otomatik bitiş/zaman aşımı MD-13/MD-10'da.

## Yeniden inceleme (`d362983`)

- **İncelenen:** `867537076e..d362983` (Developer düzeltmeleri) + Tester yeniden kontrol testleri `app/test/acceptance/md5_recheck_test.dart` (12 test).
- **Z1 giderildi.** `screen_awake.dart`: `ScreenAwake` arayüzü + `WakelockScreenAwake` (`wakelock_plus`, eklenti hatası yutuluyor; ekranın kararması testi durdurmamalı — doğru tercih). `LiveTestScreen` artık `StatefulWidget`: `initState`'te `enable`, `dispose`'da `disable` (`live_test_screen.dart:43-52`). `dispose` hem "Testi Bitir" ile çıkışı hem test sürerken ekranların kapanmasını kapsıyor. Tester doğruladı: S2'de çağrı yok; S4 açılınca bir kez "on"; 90 s boyunca ek çağrı yok; bağlantı kopukken de açık; bitişte "off"; ikinci testte yine "on"; test sürerken ekranlar kapanınca "off"; gerçek eklentiyle (testte eklenti yok) S4 hatasız açılıyor. Gerçek telefonda ekranın kararmaması manuel planın 6. adımında kalıyor.
- **Öneri düzeltmeleri, gerileme yok:**
  - Ö3: Yüzen SnackBar; 390×844 (1,0×) ve 320×568 (2,0×) ekranlarda Başlat düğmesinin üstünde kalıyor, bildirim görünürken yeni test hemen başlatılabiliyor.
  - Ö4: Yön test başlarken sıfırlanıyor. Çalışan testin yönü (kayıt ve S4 başlığı) korunuyor, sonraki G2 testi "Beklenen yönü seçin" ile yeniden seçim istiyor.
  - Ö6: `TestRun` G2'de yönsüz ve G1'de yönlü kaydı `ArgumentError` ile reddediyor, `finish` yönü koruyor.
  - Ö7: Kopma şeridinde `liveRegion` var.
  - Ö8: `FittedBox` eklendi; S4 2,0× taşma testleri yine geçiyor.
  - Ö10: Metin `SpecConfig` aralığından üretiliyor.
  - Ö12: Gereksiz dışa aktarma kaldırıldı, analyze temiz.
  - Ö13: Etiket "Testi Bitir, bitirmek için 1 saniye basılı tutun". İkinci parmak süreyi yeniden başlatmıyor, ilk parmak kalkınca basılı tutma sürüyor ve toplam 1 s'de bitiyor; bütün parmaklar kalkınca çubuk sıfırlanıyor.
  - PO notu (0,01 m) düzeltildi.
- **Ertelenenler kabul edildi.** Ö1 (monoton sayaç) ve Ö2 (kayıt hatası durumu) MD-6'da, Ö5 MD-7'de, Ö9 MD-8/MD-10'da (ADR-009 metni düzeltildi), Ö11 MD-13/MD-10'da yapılacak. **Ö2, MD-6 incelemesinde zorunlu bulgu olacak.**
- **Yeni küçük öneriler (engel değil):**
  - **Ö14** (`dashboard_screen.dart`, `margin: EdgeInsets.fromLTRB(16, 0, 16, 120)`): Sabit 120 dp, düğmenin altında neden satırı yokken yetiyor. Test bittiğinde bağlantı da kopmuşsa 320×568 ve 2,0× yazıda bildirim "Robot bağlı değil" satırını 4 s örtüyor (ölçüm: 17,5 dp üst üste binme). Düğme o anda zaten pasif. Düzeltme: alt alanın yüksekliğini ölçüp ona göre boşluk bırakmak ya da bildirimi üstte göstermek.
  - **Ö15** (`hold_to_finish_button.dart`, `formatSeconds(...).replaceAll(' s', ' saniye')`): Biçim değişirse kırılabilir. Doğrudan `'${formatDecimal(...)} saniye'` yazmak daha sağlam.
- **CI:** `68b0742`, `flutter analyze` temiz, `flutter test` → **+358: All tests passed!**
- **Karar: Onaylandı.** Zorunlu bulgu kalmadı; madde `Testte`'ye geçebilir. Birleştirme için manuel plan (`docs/test-plans/MD-5-manual.md`) ve Sena'nın onayı bekleniyor.
