# Test Raporu: MD-6 Kamera kaydı ve kare akışı (PR #8)

- **Test eden:** Tester rolü (Developer'dan ayrı alt ajan; testler kabul kriterlerinden, ADR-010'dan ve kamera eklentisinin kaynak kodundan bağımsız türetildi)
- **Test edilen kod:** `d0b84bf` (Developer'ın son commit'i) + Tester testleri
- **Ortam:** GitHub Actions `app.yml` (ubuntu-latest, Flutter stable). Kamera eklentisi CI'da çalışmadığı için S2/S4 akışı `test/support/fake_camera.dart` ile, alan mantığı (`FrameLog`, `CameraTestRecorder`, `TestSessionController`) doğrudan test edildi. Yerleşim testleri gerçek Roboto ile. Yerel kod (`MainActivity.kt`, `AppDelegate.swift`) CI'da derlenmiyor; incelemede okunarak denetlendi (`docs/reviews/MD-6.md` k).
- **Tester'ın eklediği dosyalar** (`app/test/acceptance/`):
  - `md6_harness.dart` — sahte robot + sahte kamera + sahte depolama ile S2, yaşam döngüsü olayları, saniyede N kare veren zaman ilerletme; `StopFailsCamera` (kaydetme hatası), `InterruptibleCamera` (kayıt sistemce kesilir)
  - `md6_permission_test.dart` — K1 (8 test)
  - `md6_recording_test.dart` — K2, K3, K4 (17 test)
  - `md6_lifecycle_test.dart` — arka plan, S2'den çıkış, kayıt hataları (5 test)
  - `md6_layout_test.dart` — 320×568, 2,0× yazı, açık/koyu; dokunma hedefi, `liveRegion` (9 test)
- **Sonuç (CI `a857058`):** `flutter analyze` → "No issues found!", `flutter test` → **+417 ~3: All tests passed!** MD-6 Tester testleri **39**: **36 geçti, 3 atlandı** (`skip`, gerçek ürün hataları Z1 ve Z2). İlk koşuda (`685433f`) 5 test kalmıştı; hepsi test kurulumu hatasıydı (2,0× yazıda kart tembel listede ekran dışında → `scrollUntilVisible`; uzun bitişte telemetri kesildiği için bağlantı "Koptu"ya düştü → bitişten sonra telemetri gönderildi), ürün hatası değil.
- **Karar:** K2, K3 ve K4'ün otomatik test edilebilen kısmı **geçti**. K1 Android'de **kaldı** (Z2), kayıt hatalarının bildirilmesi (ADR-010 / MD-5 Ö2) **kaldı** (Z1). Gerçek fps, 720p, 6 dk gerçek kayıt, izin pencereleri, düşük depolama, arka plan ve başlatma gecikmesi → `docs/test-plans/MD-6-manual.md` (Android + iPhone). **Birleştirilmedi**: Z1, Z2 açık ve manuel test bekliyor; madde `Geliştiriliyor`'a döndü.

## Kriter → test → sonuç

| Kabul kriteri | Test(ler) | Sonuç |
|---|---|---|
| **K1** Kamera izni istenir; reddedilirse açıklama ve ayarlara yönlendirme | `md6_permission_test`: S2 açılınca kamera bir kez açılıyor (izin sorulur); ret → "Kamera izni gerekli" kartı + açıklama + "Ayarları aç" (ayarları açıyor), Başlat pasif "Kamera izni yok"; ayarlardan izin verip dönünce (tam `inactive→hidden→paused→…→resumed` sırası) kart kalkıyor, Başlat etkin; kamera açılamadı → "Tekrar dene" yeniden açıyor; açılırken Başlat pasif "Kamera hazır değil"; kapı sırası (robot → görev → kamera); **dört görevin hepsi** kamera istiyor. **Atlanan:** "K1 refused permission is not asked again on every return" — ret sonrası `inactive→resumed` (izin penceresinin kapanması) kamerayı yeniden açıyor → Android'de pencere yeniden çıkıyor | **Kaldı (Z2)** — diğer 7 test geçti. Gerçek pencere: manuel 1–4 |
| **K2** Test boyunca video (≥ 720p) + eşzamanlı ≥ 15 fps kare akışı | `md6_recording_test` K2: S2'de kayıt yok; Başlat → kayıt + S4'te canlı önizleme, şerit yok; 3 s × 30 kare; bitişte `stop` bir kez, kamera sonraki test için hazır; ikinci test yeniden kaydediyor; kayıt başlamazsa S4 şeridi "Video kaydı başlamadı … rapor videosuz olacak", sayaç sürüyor, bitirilebiliyor. `FrameLog`: 30 ve 15 fps girişte ölçülen ≈ 30 / 15 fps (ortalama ve 2 s penceresi), boşluk yok; 1 s donma bir boşluk sayılıyor. Yapılandırma 720p / 15 fps | **Geçti** (akış). Gerçek çözünürlük ve fps çalışma anında denetlenmiyor (inceleme Ö3) → manuel 5, 6, 10 |
| **K3** Her video karesi test başlangıcına göre zaman damgasıyla eşlenebilir | `md6_recording_test` K3: `TestRun.startedAt` basma anı, kayıt **sonra** başlıyor; 420 ms platform gecikmesi `videoOffset` = 420 ms; kareler 453/486/1000/30000 ms test zamanını alıyor; video `t` + ofset = test zamanı; kare zamanı = sayaç (aynı saat, ADR-010 / MD-5 Ö1); başlangıçtan önceki kare ve ofset negatif değil (0) | **Geçti**. Arka plan sonrası eşleme → manuel 8 (inceleme Ö4) |
| **K4** 6 dk kesintisiz kayıt; depolama yetersizse test başlamadan uyarı | 6 dk ≥ G4 zaman aşımı + 5 s; **6 dk × 30 fps = 10 800 kare**: hepsi damgalı, sıralı, boşluk yok, en uzun aralık ≤ 34 ms, ortalama 30 fps, son kare 360 s; S4'te 6 dk boyunca (1 Hz telemetriyle) kayıt sürüyor, kapatma/durdurma/şerit yok, sayaç 06:00; depolama: tam `minFreeBytes` yetiyor, 1 bayt eksiği Başlat'ı kapatıyor ve "Depolama yetersiz: en az 640 MB boş alan gerekli" (360 s × 1,5 MB/s + 100 MB) yazıyor; 640 MB > 6 dk × 12 Mbit/s; okunamayan alan engellemiyor; test bitince ve uygulamaya dönünce yeniden ölçülüyor | **Geçti** (akış). Gerçek 6 dk kayıt ve düşük depolama → manuel 10–12 |
| Yaşam döngüsü | `md6_lifecycle_test`: S2'de arka plan → kamera bırakılıyor (Başlat pasif), dönünce açılıyor; kayıt sürerken 5 s arka plan → kamera kapanmıyor, kayıt sürüyor, bitişte tek `stop`; S2'den çıkınca kamera kapanıyor, sonraki kamera değişiklikleri ve yaşam döngüsü olayları S2'ye ulaşmıyor (dinleyici/gözlemci kaldırılmış) | **Geçti** |
| Kayıt hataları (ADR-010, MD-5 Ö2) | **Atlanan 2 test:** (1) "video that cannot be saved is reported after the test" — `stopRecording` hata verince S4 zaten kapanmış, S2'de "Video kaydı…" uyarısı yok; (2) "recording cut by the system is reported during the test" — kayıt kesilince S4'te şerit çıkmıyor, bitişte `CameraTestRecorder.stop` sessizce dönüyor | **Kaldı (Z1)** |
| Büyük yazı / küçük ekran / erişilebilirlik | `md6_layout_test`: 320×568, 2,0×, açık + koyu: kamera kartı (izin yok, açılamadı) baştan sona kaydırıldı, taşma yok, kart düğmesi ≥ 48×48 dp ve ekran içinde, Başlat ekranda; depolama nedeni ve Başlat ekranda; S4 kayıt şeridi ekranda, taşma yok, "Testi Bitir" ekranda. Kart: Android dokunma hedefi ve etiketli hedef kuralları geçiyor; S4 şeridi `liveRegion` | **Geçti** (kartın duyurulmaması → inceleme Ö7) |

## Bulunan hatalar

- **MD-6 Z1** — Kayıt başladıktan sonraki hatalar kullanıcıya ulaşmıyor. Adımlar: kayıt başlat → kayıt kaydedilemesin ya da test sırasında kesilsin → testi bitir. Beklenen: S4'te (kesilme anında) ve S2'de "Video kaydı…" uyarısı. Gerçekleşen: uyarı yok, S2'de yalnız "Test bitti". Kanıt: `md6_lifecycle_test.dart` iki `skip`'li test. Düzeltme önerisi: `docs/reviews/MD-6.md` Z1.
- **MD-6 Z2** — Android'de izin reddi sonrası izin penceresi yeniden açılıyor. Adımlar: ilk açılışta "Reddet" → pencere kapanınca uygulama `resumed` olur. Beklenen: kart görünür, pencere yeniden çıkmaz. Gerçekleşen: `resumed`'da `open()` yeniden çağrılıyor (`camera_android_camerax` her açılışta izin istiyor). Kanıt: `md6_permission_test.dart` `skip`'li test; gerçek telefonda manuel adım 2–3.

## Manuel test

`docs/test-plans/MD-6-manual.md` — 14 adım, Android ve iPhone ayrı sütun: izin ver/reddet/ayarlardan ver, canlı önizleme, **720p** ve **fps** (`ffprobe`), **başlatma gecikmesi** (videonun ilk karesindeki kronometre), **arka plan/ön plan** (kayıt sürerken ve yokken), **6 dk 10 s** kesintisiz kayıt, **düşük depolama** (< 640 MB) ve kayıt sırasında dolan depolama, kamerayı başka uygulamanın alması, büyük yazı ve ekran okuyucu.

## Yeniden kontrol (`11e7e2f`)

- **Kod:** Developer düzeltmeleri `67b9d91`. Önceden atlanan 3 test (Z1 ×2, Z2) artık `skip`'siz geçiyor.
- **Eklenen:** `md6_recheck_test.dart` (21 test).
  - Z2: yalnız `inactive` kamerayı bırakmıyor; reddedilmişken gerçek arka plandan sonra bir kez soruluyor, pencere kapanışı döngü yapmıyor; kayıt sürerken arka plan.
  - Reddedilmiş kartta "Tekrar dene" (≥ 48 dp; hâlâ ret → kart kalıyor; izin verilmiş → kart kalkıyor, Başlat etkin).
  - Z1: kesilmede S4 şeridi + "KAYIT YOK" + sayaç sürüyor; S2 uyarı kartı ilk hatayı koruyor ve "Kapat" ile kalkıyor; kaydetme hatası kartı; başarısız başlangıçtan sonraki iyi test uyarısız; ham istisna metni yok; bitişten sonraki kesilme bildirilmiyor.
  - Ö3: 480p'de uyarı (Başlat engellenmiyor), 1280×720 ve 720×1280'de uyarı yok, ret kartı varken uyarı yok.
  - Ö10: 6 dk = 300 + 5 + 55 s, 640 MB.
  - 320×568, 2,0× yazı, açık/koyu: iki düğmeli kart, video uyarı kartı, düşük çözünürlük notu, "KAYIT YOK" satırı taşmıyor.
  - Kamera kartı `liveRegion`.
- **İlk koşu** (`70325da`) 3 test kaldı. İkisi kurulum hatasıydı: ikinci testten önce telemetri gönderilmediği için bağlantı "Koptu"ya düşmüştü. Üçüncüsünde ölçüm yanlıştı: `Tooltip`'in 40 dp ikon boyutuna bakılmıştı, `IconButton` hit alanı ise 48 dp. Hiçbiri ürün hatası değil.
- **CI `11e7e2f`:** `flutter analyze` → "No issues found!", `flutter test` → **+441: All tests passed!** (atlanan yok). MD-6 Tester testleri **60/60 geçti**.
- **Karar:** Otomatik test edilebilen kriterlerin hepsi geçti; madde `Testte`. Ö13 (Android'de kesilme sinyali yok) ve Ö14 (kesilme sonrası denetleyici durumu) CI'da sahte kamerayla görülemez; manuel plan adım 12 ve MD-11'de ele alınacak. **Birleştirilmedi:** manuel test (Android + iPhone) bekliyor.
