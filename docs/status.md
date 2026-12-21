# Durum

_Son güncelleme: 23.11.2026, 22:40_

## 21.12.2026 – Küp işaretçiler, simülatör, OpenCV denemesi, teslim
- `main`'e eklenenler:
  - **MD-19:** Robotun dört yüzünde işaretçi var: ön 0, sağ 3, arka 4, sol 5 (ADR-018).
  - **Ekran simülatörü:** `tools/robot_sim`, `mock_robot.py --sim`.
  - **İşaretçi PDF'i:** 6 işaretçi.
  - **Teslim rehberi:** `docs/teslim-rehberi.md`.
- **OpenCV denemesi** (`feature/opencv-spike`, `main`'e alınmadı; karar bekliyor). Ölçümler GitHub'ın Linux sunucusunda yapıldı:
  - **Bulunan işaretçi:** İkisi de 47/47; yanlış kimlik 0.
  - **Köşe hatası:** OpenCV 0,36 px, Dart 0,13 px.
  - **Tam kare süresi:** OpenCV 6–9 ms, Dart 16–31 ms. Dart pencereyle 3–8 ms.
  - **Android release (arm64):** 30,8 MB; `libdartcv.so` 11,1 MB.
  - **Derleme süresi:** Debug APK 5,5 dk'dan 14 dk'ya çıktı. Bütün ABI'ler için release 21 dk sürdü.
  - **iOS:** Derleme 11 dk sürdü. OpenCV kullanılmadığı için ağaç budamada atıldı; gerçek boyut, bağlandığında ölçülecek.
  - **Risk:** Test sürecinin kapanışında bir kez OpenCV kaynaklı segfault oldu.
  - **Android release lint:** Lint çökmesi `android/build.gradle.kts`'de atlatıldı. Bu düzeltme şu an yalnız denemenin dalında.
- **Sıradakiler:**
  - Telefonda simülatörle deneme, ardından OpenCV kararı.
  - MD-7…MD-19 için bağımsız inceleme.
  - Ekip talepleri R1–R6, M1–M6.

## 20.12.2026 – main'e birleştirme
- Sena'nın isteğiyle `release/try-1` (deneme-14, 5e1c653) `main`'e birleştirildi. Birleştirmede MD-7–MD-15, demo modu, Raporlar sekmesi ve MD-18 (Bluetooth LE) var. CI yeşil.
- Bağımsız inceleme ve test adımı henüz yapılmadı. Bu yüzden maddeler backlog'da hâlâ "İncelemede". Bulgular çıkarsa `main` üzerinde düzeltilecek.

## 18.12.2026 – Bluetooth LE (MD-18)
- Sena'nın kararı: robot bağlantısı yalnız Bluetooth LE olacak, Wi-Fi kaldırıldı. Robot ekibinin GATT düzeni uygulamaya işlendi (ADR-016).
- Deneme sürümü: APK `deneme-14` (`release/try-1` @ 5e1c653). Demo modu, Raporlar sekmesi ve BLE bu sürümde. CI yeşil.
- Sahte robot artık ESP32'yi BLE ile taklit ediyor: `python tools/mock_robot/mock_robot.py` (`--na` ile bugünkü yazılım gibi).
- Robot ekibine açık sorular `docs/ekip-talepleri.md` R1–R6'da: şarj değerleri, eğim birimi, pil gerilim aralığı, 1 Hz, reklam/cihaz adı, düşme bilgisi.
- Sıradakiler:
  - Gerçek ESP32 ile bağlantı denemesi.
  - PR #9–#16 için bağımsız inceleme ve test, ardından `main`'e sırayla birleştirme.
  - iOS'ta BLE izni gerçek cihazda denenecek.

## 02.12.2026 akşam – deneme sürümü
- **Telefona kurulabilir Android sürümü:** GitHub Releases → "Deneme sürümü 4" (`cdtp-deneme.apk`), dal `release/try-1`. Rehber: `docs/deneme-rehberi.md`, yazdırılacak işaretçiler: `docs/cdtp-isaretciler.pdf`.
- **İçerik:** MD-7 ile MD-15 arasındaki işler yığılı dallarda (PR #9–#14). Hepsi CI'da analyze ve test temiz (release/try-1). Bağımsız inceleme: MD-8 iki tur yapıldı, düzeltmeler hazır. MD-7 ve MD-9–MD-15 için inceleme henüz yapılmadı.
- **CI notu:** `pull_request` olayları Actions'ta tetiklenmiyor; `push` olayları çalışıyor. Bu yüzden `app` iş akışı artık feature/ ve release/ dallarına her gönderimde de çalışıyor.
- **Açık:** PDF rapor (Türkçe yazı tipi), iOS derlemesi (Apple hesabı ve Mac), gerçek telefonda ölçümler (MD-6/MD-8 manuel planları).

## Biten
- Roller, iş akışı, şartname özeti, ADR-001…006, protokol taslağı v0.1.
- Backlog MD-1…MD-15 onaylandı.
- **MD-1 Bitti:** Flutter iskeleti (`app/`), `spec_config.dart`, açık/koyu tema, Türkçe, CI (PR #2). Reviewer bulgusu (pycache) giderildi.
- **MD-6 Bitti (CI):** kamera S2'de açılır; izin reddinde açıklama + Ayarları aç / Tekrar dene; 720p video + eşzamanlı analiz kareleri (`startVideoRecording(onAvailable)`), her kare test başlangıcına göre zaman damgalı, video ofseti; 6 dk için boş alan kontrolü; kayıt başlamaz/kesilir/kaydedilemezse S4 şeridi ve S2 uyarısı. PR #8, 2 inceleme turu (Z1 video hatası görünmüyordu, Z2 Android izin döngüsü). **Telefonda doğrulanmadı** (gerçek fps, 6 dk kesintisiz, gecikme): Sena kararı gereği MD-15 kurulumunda, plan `docs/test-plans/MD-6-manual.md`. MD-11'e not: video süresi test süresiyle karşılaştırılacak (Ö13), arka plan duraklamaları kayda (Ö4).
- **MD-5 Bitti:** S2 görev kartları + kalibrasyon satırı + Başlat (neden yazılı), G2 yön seçimi (varsayılan yok, her testte sıfırlanır), S2b Görev Kriterleri (sayılar SpecConfig'ten), S4 canlı test (0,1 s sayaç, Pil·Eğim·Bağlantı, kopma şeridi, 1 s basılı tut Bitir, geri kapalı, ekran açık). PR #7, 358 test. İnceleme Z1 (wakelock) giderildi. Ertelenenler: Ö1 monoton saat + Ö2 kayıt hatası durumu (MD-6'da zorunlu), Ö5 kurulum durumu uygulama düzeyine (MD-7), Ö9 değerlendirme eşikleri (MD-8/10), Ö11 otomatik bitiş/zaman aşımı (MD-13/10), Ö14–Ö15 küçük. Telefonda manuel plan: `docs/test-plans/MD-5-manual.md`.
- **MD-4 Bitti:** Ana Panel'de canlı pil %, "Şarj oluyor", eğim (1 ondalık) + yarım daire gösterge, 10° üzeri uyarı, 2 s'den eski veride gri + "Bağlantı yok" (PR #6). 236 test. İnceleme Z1 (2× yazıda rozet taşması) ve 6 öneri giderildi. **Ö4-1 tamamlandı.** Telefonda okunurluk planı: `docs/test-plans/MD-4-manual.md`.
- **MD-17 Bitti:** Bağlantı ayarları ekranı (adres, port, yol; varsayılan yok), mesaj biçimi tek adaptörde (PR #5). 187 test. İnceleme Z1 (kapsam boşluğu) Tester testleriyle kapandı; Ö1, Ö2, Ö6, Ö7 giderildi. Tasarım Rev 9 (S1, S1 ilk açılış, S1b) Sena tarafından onaylandı (30.11.2026).
- **MD-3 Bitti:** Robota bağlanma: adres hatırlama, Bağlı/Zayıf/Koptu (1,5 s / 2 s), otomatik yeniden bağlanma, Hz ve kayıp mesaj, saat eşleme, yalnız ping gönderimi (PR #4). 154 test; CI'da gerçek sahte robotla 3 entegrasyon testi (Koptu son veriden 2037 ms sonra, sunucu dönünce 441 ms'de Bağlı). İnceleme Z1, Z2 ve 7 öneri giderildi. Telefonda manuel test planı: `docs/test-plans/MD-3-manual.md`.
- **MD-16 Bitti:** Sahte robota yön açısı, anında şarj olayı, saat eşlemesi, 43 test (PR #3). Reviewer önerileri Ö1, Ö3, Ö4 giderildi.
- **MD-2 Bitti:** Sahte robot sunucusu, 5 senaryo, 17 test (PR #1). Reviewer bulguları Ö1, Ö2, Ö4, Ö5 giderildi.
- Görev bazlı ölçülebilir kriterler **v2.4** (`docs/task-criteria.md`): iki bağımsız incelemenin bulguları (Z1–Z9, Y1–Y8, N1–N3, R1–R5, K1–K3, V1–V3; beş inceleme turu) ve Sena'nın 4 kararı işlendi (kutu otomatik, yön açısı telemetriden, şarj olayı anında, sıkı eşikler yalnız bilgi). yer tutucu mesaj biçimi. Yeni madde MD-16.
- **Tasarım onaylandı** (Rev 3): S4 dikey, canlı kriterler (S4), uygulama içi kriter ekranı (S2b), gruplu rapor (S6), istasyon işaretçisi (S3), kriter panosu.

- **Karar (Sena, 30.11.2026):** Robot tarafı tanımlanmaz; bağlantı uç noktası Ayarlar'dan, mesaj biçimi tek adaptörde (ADR-008). `docs/protocol.md` ve elektronik/kontrol ekibi talepleri kaldırıldı. MD-17 açıldı.

## Sırada
1. Sena: MD-3'ü telefonda dene (`docs/test-plans/MD-3-manual.md`).
2. Developer: MD-8 ArUco takibi (çekirdek hazır: saf Dart algılayıcı + poz + izleyici, PR #9), ardından MD-7 kalibrasyon.

## Açık sorular / ekiplerle konuşulacaklar
- Diğer ekiplere iletilecekler ve cevap beklenen sorular: **`docs/ekip-talepleri.md`**.

## Notlar
- Bulut çalışma alanı Flutter SDK indiremiyor; analyze/test GitHub Actions'ta çalışıyor, hatalar check annotation'ı olarak okunuyor.
- Flutter 3.47+ `material_ui` paketine geçiş (ADR-006).

## Bloklayıcılar
- Yok.
