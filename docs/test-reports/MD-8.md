# Test Raporu: MD-8 ArUco ile konum, mesafe ve yön takibi (PR #9)

- **Test eden:** Tester rolü. Developer'dan ayrı bir alt ajan; testler kabul kriterlerinden ve `task-criteria.md` v2.4'ten türetildi.
- **Test edilen kod:** `a21e8a7` (Developer'ın son commit'i) + Tester testleri.
- **Ortam:** GitHub Actions `app.yml` (ubuntu-latest, Flutter stable). Kamera eklentisi CI'da çalışmıyor. Bu yüzden algılayıcı, poz ve izleyici doğrudan, OpenCV ile üretilmiş karelerle test edildi.

## Bağımsız oracle

`app/test/fixtures/aruco/md8/gen_md8.py` (OpenCV 5.1, Tester'ın kendi kodu) kullanıldı. Uygulamanın çizicisi ya da algılayıcısı kullanılmadı.

- **İşaretçiler:** `cv2.aruco.generateImageMarker` ile üretildi, 4× üst örneklemede `cv2.warpPerspective` ile yerleştirildi, sonra `INTER_AREA` ile küçültüldü.
- **Kamera:** 1280×720, 65°, 0,8 m yükseklikte, 10° aşağı bakıyor.
- **Robot işaretçisi:** 10 cm, 0,35 m yükseklikte.
- **Kareler:** 36 kare (`.pgm.gz`, toplam 0,4 MB) ve her biri için JSON. JSON'da şunlar var:
  - gerçek köşeler, poz ve zemin konumu,
  - OpenCV'nin kendi algılayıcısının σ = 3 gürültüyle bulduğu id'ler.
- **Üretecin doğruluğu:** Yakın ve büyük bir işaretçide kenar geçişi gerçek kenara 0,08 px uzaklıkta.
- **Gürültü:** Testlerde Dart tarafında her kareye ayrı tohumla eklendi (σ 3–4).

## Tester'ın eklediği dosyalar

`app/test/acceptance/`:
- `md8_harness.dart`: fikstür okuma, gürültü, köşe ve açı hatası
- `md8_detection_test.dart`: K1, algılama, köşe sırası, poz, yanlış pozitif (21 test)
- `md8_accuracy_test.dart`: K2, 1,0 m ± 5 cm, yön (10 test)
- `md8_events_test.dart`: K3–K6, T0, T1, T2, T9, T12 ve zaman damgası (26 test)
- `md8_performance_test.dart`: kare süresi (1 test)

## Sonuç (CI `477012e`)

- `flutter analyze` → "No issues found!"
- `flutter test` → **+541 ~7: All tests passed!**
- MD-8 Tester testleri: **58** test; **51 geçti, 7 atlandı** (`skip`, gerçek ürün hataları Z1–Z7, `docs/reviews/MD-8.md`).
- İlk koşuda (`4364553`) iki test kaldı. İkisi de ürün hatasıydı (Z6, Z7). Testler gevşetilmedi, `skip` ile bırakıldı. Z6 için ayrıca geçen bir test eklendi: dağınık sahnede 0/1/2 id'leri hiç çıkmıyor.

**Karar:** Aşağıdakiler otomatik testle **geçti**:
- K1 (konum ve yönelim her karede),
- K2'nin sentetik kısmı (1,0 m ± 5 cm),
- T2,
- T12'nin eşik kısmı,
- K4 (zaman damgası),
- T9'un gerçek kutu karelerindeki davranışı.

**Kalanlar:**
- T0 (Z1), T1 kısa kayıp (Z2), T12 baştan kayıp (Z3), T9 tek kare (Z4), başlangıç konumu (Z5), yanlış pozitif (Z6), küçük ve dönük işaretçi (Z7).
- K2'nin gerçek video kısmı ve K7 telefonda yapılacak: `docs/test-plans/MD-8-manual.md`.

**Birleştirilmedi.** Madde `Geliştiriliyor`'a döndü.

## Kriter → test → sonuç

| Kabul kriteri | Test(ler) | Sonuç |
|---|---|---|
| **K1** Her analiz karesinde konum (m) ve yönelim (°) | `md8_detection_test`: 13 sahne × 2 gürültü tohumu. Hepsinde id'ler OpenCV'nin bulduklarının üst kümesi; yanlış id yok. Sahneler: 2,0/3,0 m yanal, kameraya doğru, 40° eğik, bulanık (σ 1,3 px), düşük kontrast (95/150), %30→110 ışık eğimi, yarı gölge, 60° perspektif, 5 işaretçi (90/180/270/33° dönük), 1 cm beyaz boşluk + koyu gövde (1,5 ve 2,5 m), kutu 3 m. Ölçülenler: köşe hatası **0,01–0,18 px** (sınır 0,5–0,8); konum hatası **0,01–1,07 cm** (sınır 1–3 cm); yukarı ekseni 2–3 m'de **≤ 0,75°**, normal ≤ 1,5°. Dönmüş işaretçilerde köşe-0 = basılı sol-üst (< 1 px). Kapatılmış işaretçiler yanlış id vermiyor. | **Geçti.** Atlanan: 6 cm kutu, 3 m, 45° dönük. OpenCV buluyor, uygulama bulamıyor → **Kaldı (Z7)** |
| Yanlış pozitif | Satranç tahtası, düz kareler, beyaz noktalı kare, yazı, diskler, 5×5 / 6×6 / AprilTag işaretçileri; σ 4; 4 tohum. Tek renk ve σ 20 gürültü. | 0/1/2 id'si **hiç yok** → geçti. AprilTag 36h11 **id 9** olarak okunuyor; OpenCV hiçbir şey bulmuyor → **Kaldı (Z6)** |
| **K2** 1,0 m harekette hata ≤ ±5 cm | `md8_accuracy_test`: 9 senaryo × 2 tohum. Her biri 9 başlangıç + 9 bitiş karesi, 15 fps, tam boru hattı (`FrameAnalyzer` → `MotionTracker`, T0). Mesafe hataları (cm): yanal 2,0 m −0,07; yanal 2,5 m −0,08; yanal 3,0 m +0,35; kameraya doğru +0,17; uzaklaşan (arka yüz) **−0,74**; 30° çapraz −0,14; 40° eğik −0,20; sol yüz −0,08; başta 4° öne eğik −0,31. İleri işareti hepsinde +; yön ±3°; T2 bir kez. | **Geçti** (sentetik, kamera parametreleri tam doğru). Gerçek video ve varsayılan 65°'nin gerçek telefondaki hatası (inceleme Ö9) → manuel 1–5 |
| Yön açısı | 0° → 30° sola dönüş, ölçülen **+30,07°**. | **Geçti** |
| **K3** Kısa kayıpta (< 1 s) takip sürer; uzun kayıp uyarı ve kayıt | T12: tam 1,0 s boşlukta kayıp yok; 1,056 s'de `markerLost` (zaman = son görülme), sonra `markerFound`; 792 ms'lik tekrar eden kayıplarda olay yok, izleme sürüyor. S4 şeridi Developer'ın `camera_flow_test`'inde test edilmiş. Atlanan testler: (1) pencerede tek kayıp kare T1'i "belirlenemedi" yapıyor (**Z2**); (2) baştan beri görünmeyen işaretçi için olay yok (**Z3**). | **Kaldı (Z2, Z3).** Eşik doğru |
| **K4** Ölçümler zaman damgalı | Her örnek kendi kare zamanını taşıyor, görünmeyen kareler de (konum `null`). | **Geçti** (kalıcı kayıt MD-11) |
| **K5** Kutu (ID 2), T9 | Sınırlar: 0,099 → olay yok; 0,101 → uyarı; 0,199 → uyarı; 0,201 → düştü. Robotla birlikte 1 m → olay yok. OpenCV kareleri 2,5 ve 3,0 m: taşındı → olay yok (fark 0,000–0,002 m); 15 cm kaydı → yalnız uyarı (0,148–0,152 m); yere düştü → düştü (0,302–0,305 m); kutu her karede görüldü. Atlanan: tek bir bozuk kutu karesi "düştü"yü kilitliyor (**Z4**). | **Kaldı (Z4).** Diğerleri geçti |
| **K6** T1, T2, T12 olayları | T2: 0,09 m'de olay yok; 0,10 m'de bir kez, medyan nedeniyle bir kare geç; yan ve geri hareket de sayılıyor. T1: ±1,4 cm → hareketsiz, ±2 cm → değil; pencere t'de bitiyor (adımdan hemen sonra hareketsiz değil, 1 s sonra hareketsiz). Durağan işaretçi, yalnız kamera gürültüsü (σ 4), süzülmüş 1 s aralığı: **2,0 m 0,5 mm; 2,5 m 1,0 mm; 3,0 m 3,6 mm; kameraya bakan 1,9 mm**. T0: tek karelik 0,30 m sıçrama hiçbir şeyi değiştirmiyor. Atlanan: (1) iki karelik (< 0,3 s) sıçrama T2'yi tetikliyor (**Z1**); (2) bozuk ilk kare bütün konumları kaydırıyor (**Z5**). | **Kaldı (Z1, Z5).** Diğerleri geçti |
| **K7** Gerçek robotla 2–3 m titreşim | Otomatik testte yalnız ArUco gürültüsü ölçüldü: 3 m'de ≤ 3,6 mm, 3 cm'lik T1 sınırının %12'si. Robotun salınımı yalnız gerçek robotla ölçülebilir. | **Manuel 6–7** |
| Performans | 1280×720, CI x86 JIT: tam kare **22–31 ms**; `FrameAnalyzer` pencereyle **2,5 ms** (tek işaretçi), **10 ms** (5 işaretçi), dağınık sahnede pencere yok **27 ms**. Telefon tahmini (ARM AOT) 1,5–3 kat. | Bilgi. Telefonda ölçüm → manuel 8 |

## Bulunan hatalar

Ayrıntı ve düzeltme önerileri: `docs/reviews/MD-8.md`. Her biri `skip: true` ve `// MD-8 Zx` yorumuyla işaretli bir testle kanıtlandı.

| # | Adım | Beklenen | Gerçekleşen | Test |
|---|---|---|---|---|
| Z1 | Duran robot, 2 kare boyunca 0,30 m sıçrama | Olay yok, hareketsiz | `moveStarted`, T1 bozuk | `md8_events_test` T0 |
| Z2 | Duran robot, 1 kare işaretçi yok | `isStillAt` = true | `null` | `md8_events_test` T1 |
| Z3 | İşaretçi test boyunca hiç görünmüyor | `markerLost` olayı | Olay yok | `md8_events_test` T12 |
| Z4 | Kutu bir karede 0,25 m sapıyor | `boxFallen` yok | `boxFallen`, geri dönmüyor | `md8_events_test` T9 |
| Z5 | İlk kare 6 cm hatalı, robot duruyor | Konum ≈ 0 | Bütün konumlar 6 cm kayık | `md8_events_test` T0 |
| Z6 | Sahnede bir AprilTag var | `DICT_4X4_50` yok | id 9 | `md8_detection_test` dağınık sahne |
| Z7 | 6 cm işaretçi, 3 m, 45° dönük | id 2 bulunur (OpenCV buluyor) | Bulunmuyor | `md8_detection_test` |

## Manuel test

`docs/test-plans/MD-8-manual.md` 12 adımdan oluşuyor:
- metreyle ölçülmüş 1 m (yanal, kameraya doğru, çapraz; 2 / 2,5 / 3 m), 0,80 / 1,20 m;
- durağan işaretçi gürültüsü;
- gerçek robotla 2–3 m titreşim (K7);
- kare süresi;
- dört ışık koşulu;
- kayıp şeridi ve TalkBack/VoiceOver;
- kutu (T9);
- açık temada okunabilirlik.

Sena, MD-15 kurulumundan sonra uygulayacak.

## Yeniden kontrol (CI `b87418e`, Developer `e2b23e5` üzerine)

- `flutter test` → **+563 ~3: All tests passed!**
- Z1–Z7 için atlanan 7 test açıldı ve hepsi geçiyor.
- Yeni `md8_recheck_test.dart`: 11 test, 8'i geçti, 3'ü atlandı.
  - Gerçek hareket ölçümleri: 0,5 m/s ve 1 m/s'de 15 fps'te T2 gecikmesi 100–133 ms; 8 fps'te 50 ms; 4 fps'te 550 ms ve 25 cm basamak (Ö15). Son konum her durumda ±5 mm, robot sonda hareketsiz.
  - Kayıp işaretçi 1,0 m hareketten sonra 0,33 s içinde kabul ediliyor.
  - Kutu tabanı bozuk ilk kareye dayanıklı; gerçek düşme bulunuyor.
- **Kalanlar:** Z8 (bozuk ilk kare → sahte T2) ve Z9 (`finish` başlangıç tamponunu atıyor). Ayrıntı: `docs/reviews/MD-8.md` "Yeniden inceleme".
- Madde `Geliştiriliyor`'da kalıyor.
