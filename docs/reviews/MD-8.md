# İnceleme: MD-8 ArUco ile konum, mesafe ve yön takibi (PR #9)

- **İnceleyen:** Reviewer rolü. Developer'dan ayrı bir alt ajan, kodu ilk kez gördü.
- **İncelenen commit:** `a21e8a7` (`feature/MD-8-aruco`)
- **Kapsam:**
  - `lib/domain/vision/*`: `aruco_detector`, `aruco_dictionary`, `geometry`, `marker_pose`, `frame_analyzer`, `motion_tracker`, `analysis_worker`, `gray_image`
  - `lib/data/camera/frame_to_gray.dart`, `plugin_camera_service.dart`
  - `lib/features/test_run/tracking_controller.dart`, `live_test_screen.dart`, `lib/features/dashboard/dashboard_screen.dart`
  - `spec_config.dart`, `camera_config.dart`, ADR-011 ve Developer testleri
- **Ölçüt:** `docs/backlog.md` MD-8 (K1–K7), `docs/task-criteria.md` v2.4 (T0, T1, T2, T9, T10, T12, O2, O4), ilke "jüri Geçti derken uygulama Kaldı dememeli", `docs/ekip-talepleri.md` M1–M5, S4 tasarımı.
- **Bağımsız doğrulama:**
  - OpenCV 5.1 ile ayrı bir üreteç yazıldı: `app/test/fixtures/aruco/md8/gen_md8.py`. 36 kare, 1280×720.
  - Sözlük kodları ve dönmeler OpenCV'den yeniden türetildi.
  - Ayrıntı: `docs/test-reports/MD-8.md`.
- **Karar:** **Değişiklik gerekli.** 7 zorunlu bulgu var.
  - Algılayıcı ve poz matematiği doğru ve çok isabetli. 1,0 m'lik harekette 9 senaryoda hata en çok 0,74 cm.
  - Zorunlu bulguların beşi T0/T1/T9/T12 tanımlarının eksik ya da sıkı uygulanması. Bunlar uygulamanın jüri Geçti derken Kaldı demesine yol açabilir.
  - Kalan ikisi algılayıcıda: biri yanlış pozitif, biri küçük işaretçinin kaçırılması.
  - Ayrıca 14 öneri var.
  - Madde `Geliştiriliyor`'a döndü.

## Kontrol listesi

| # | Madde | Sonuç |
|---|---|---|
| a | Kapsam | Yalnız MD-8. Değerlendirme MD-10'a, kayda yazma MD-11'e, kalibrasyon MD-7'ye bırakılmış. K4'teki "test kaydına yazılır" kısmı şimdilik `MotionTracker.samples/events` (zaman damgalı) ile karşılanıyor; kalıcı kayıt MD-11'de. Bu kabul edilebilir. |
| b | Geometri ve köşe sırası | Kabuk "y-yukarı CCW" sırasında; bu, görüntüde saat yönüne ve pozitif işaretli alana karşılık geliyor. Kod çözme homografisi (0,0)→(6,0)→(6,6)→(0,6) aynı yönde. Dönme sonrası `k = (4 − rot) % 4` kaydırması OpenCV sırasını (TL, TR, BR, BL) veriyor. Bu, 90/180/270/33° dönmüş 5 işaretçide köşe-0 hatası < 1 px ile doğrulandı. Alt-piksel kenar: normalde yarı-yoğunluk geçişi, TLS doğru ve kesişim. Köşe hatası 0,01–0,18 px; OpenCV `CORNER_REFINE_SUBPIX` aynı karelerde 0,15–0,7 px'te kaldı. |
| c | Poz | Homografi ayrıştırması, simetrik ortonormalleştirme ve sol-çarpımsal Gauss–Newton kullanılıyor. Jacobian (−[Rp]×, I) doğru. 2–3 m'de "yukarı" ekseni hatası ≤ 0,75°, normal ≤ 1,5°. Düzlemsel poz belirsizliği (iki çözüm) denemelerde ortaya çıkmadı; 10 cm işaretçi 3 m'de 33 px olduğu için marj var. `rmsErrorPx` son güncellemeden önce hesaplanıyor (önemsiz). |
| d | Sözlük ve düzeltme | Kodlar OpenCV `DICT_4X4_50` ile birebir aynı. Dönmeler dahil en küçük Hamming uzaklığı 4, yani 1 bit düzeltme belirsiz değil. Ancak OpenCV'nin varsayılanı bu sözlükte 0 bit düzeltme yapıyor (0,6 × 1 → 0). Bu düzeltme yanlış pozitif üretiyor (Z6). |
| e | Yanlış pozitif | Satranç tahtası, düz kareler, yazı, diskler ve 5×5 / 6×6 işaretçiler hiçbir id vermiyor. AprilTag 36h11 ise id 9 olarak okunuyor (Z6). 0/1/2 id'li yanlış pozitif görülmedi. Bilinmeyen id'leri `FrameAnalyzer` zaten atıyor. |
| f | T0/T1/T2/T9/T12 ↔ task-criteria | T2 doğru: ≥ 0,10 m, zemin düzleminde, süzülmüş konumla, bir kez. T12 eşiği doğru (> 1,0 s, olay zamanı = son görülme). Eksik ve sıkı noktalar Z1–Z5'te. T1'deki "konum aralığı" en büyük ikili uzaklık (çap) olarak yorumlanmış (Ö2). |
| g | Zemin çerçevesi, yön, `MarkerFace` | `left = up × forward` sağ elli (x ileri, y sol, z yukarı). Sağ/sol yüz yönleri doğru: sağ yüzde robotun önü izleyicinin sağında (+x). Yön açısı CCW+ yani sola dönüş +. Bu, 30° sola dönüşte +30,07° ile doğrulandı. Çerçeve tek bir ham kareden kuruluyor (Z5). Başlangıçtaki robot eğimi de çerçeveye giriyor (Ö10). |
| h | Isolate ve kare düşürme | En çok bir kare işlemde, meşgulken gelen kare atılıyor. Isolate `close`'da öldürülüyor, portlar kapanıyor. `begin()` nesil sayacıyla eski sonuçları atıyor. Isolate çökerse sessizce takılıyor (Ö3). Test bittikten sonra gelen sonuç izlemeye ekleniyor (Ö8). |
| i | Arama penceresi | Pencere, robot ve bilinen işaretçilerin kapsayıcısı ± 4 kenar boyu. Robot pencerede bulunamazsa aynı kare tam taranıyor. Kırpma görüntüyü kopyalamıyor, ofset doğru. İstasyon pencere dışında kalırsa bir daha aranmıyor (Ö13). |
| j | Performans | CI (x86, JIT) üzerinde 1280×720 kare: tam kare 22–31 ms, pencereyle 2,5–10 ms. Telefonda (ARM, AOT) tahmin: tam kare 40–90 ms, pencere 5–30 ms. 15 fps hedefi pencereyle tutulur; işaretçi kayıpken ~10–20 fps. Ayrıca tam karede kare başına ~13 MB tampon ayrılıyor (Ö5). iOS'ta her kare UI isolate'inde griye çevriliyor (Ö4). Telefonda ölçüm → manuel plan. |
| k | S4 şeridi ve erişilebilirlik | Şerit 1 s'den uzun kayıpta çıkıyor, `Semantics(liveRegion)` ile duyuruluyor, hiç görülmediyse de 1 s sonra çıkıyor (doğru). Eksikler (Ö11): açık temada kontrast 3,47:1, metin 14 sp, analiz yapılamadığında yanıltıcı metin. |
| l | Eşikler | 0,10 / 0,20 / 0,03 / 1 s / 0,2 s / 0,15 m `SpecConfig`'te. T0'ın "0,3 s" değeri yok (Z1). `isStillAt` kapsama sınırı için `markerLostAfter ~/ 4` kullanıyor (Ö1). |
| m | Testler | Developer testleri anlamlı: 640×360 OpenCV fikstürleri, Dart çizimi, izleyici olayları. Eksikti: 1280×720, 2–3 m, bulanıklık/ışık/gölge, dar beyaz boşluk, yanlış pozitif, T9'un gerçek kutu işaretçisiyle denenmesi, tanımların sınırları, kısa kayıplı T1. Bunları Tester ekledi. |
| n | Güvenlik | Ağ girdisi yok. Görüntü boyutu `GrayImage` kurucusunda denetleniyor. |

## Zorunlu bulgular

**Z1 — T0'ın "0,3 s'den kısa sıçramalar yok sayılır" kısmı uygulanmamış**
(`motion_tracker.dart:355-375`, `spec_config.dart:88`)

- 15 fps'te 3 karelik medyan yalnız tek karelik sıçramayı siler. İki karelik (133 ms) bir sıçrama süzgeçten geçer.
- Sonuç: T2 erken tetiklenir, T1 penceresi bozulur. Örneğin G2'deki 3 s durma "sağlanmadı" görünür; jüri Geçti derken uygulama Kaldı der.
- Tanımın kendisi de tutarsız: 0,2 s'lik bir medyan, 0,3 s'lik sıçramayı silemez.
- Kanıt: `md8_events_test.dart` "a jump shorter than 0,3 s (two frames) is ignored" (skip).
- **Düzeltme:** İki seçenek var:
  - (a) Sıçrama reddini ayrı bir adım olarak ekleyin. Süzülmüş konum, son kabul edilen konumdan T1 aralığından fazla uzaklaşırsa ve yeni konum 0,3 s boyunca tutarlı kalmazsa eski konum korunur.
  - (b) PO'ya dönüp tanımı tek sayıya indirin: medyan penceresi ≥ 0,6 s olursa 0,3 s'lik sıçramalar silinir ama gecikme artar.
  - Hangisi seçilirse seçilsin 0,3 s `SpecConfig`'e girmeli.

**Z2 — T1: pencerede tek bir kayıp kare varsa hareketsizlik "belirlenemedi" oluyor**
(`motion_tracker.dart:388`)

- `win.any((s) => !s.robotVisible)` olduğunda sonuç `null`.
- K3'e göre 1 s'den kısa kayıpta takip sürmeli. O4'e göre ise "ölçülemedi" yalnız T12 kaybında (> 1 s) gerekir.
- 15 fps'te tek bir algılama kaçağı bile G2'deki 3 s durmayı ya da G4/A4'teki 5 s beklemeyi belirsiz yapar ve karar Kaldı olur.
- Kanıt: "a short marker gap (< 1 s) inside the window keeps T1 decidable" (skip).
- **Düzeltme:** Görünmeyen örnekleri pencereden çıkarın. Yalnız şu durumlarda `null` döndürün:
  - pencere içinde ardışık görünür iki örnek arası > `markerLostAfter` ise,
  - pencerenin başı ya da sonu kapsanmıyorsa,
  - görünür örnek sayısı < 2 ise.

**Z3 — Testin başından beri görünmeyen işaretçi T12 olayı üretmiyor**
(`motion_tracker.dart:345-351`)

- `_checkLost` için önce bir görülme gerekiyor. Robot işaretçisi hiç görülmezse, ya da kameraya giren biri yüzünden ilk saniyelerde görülmezse, `events` boş kalır.
- S4 şeridi bunu gösteriyor (`isLostAt` `null`'da `true`), ama kayıtta iz kalmıyor. MD-10 O4 "ölçülemedi"yi bu yüzden kuramaz.
- Ayrıca test, kayıp sürerken biterse son kayıp ancak bir sonraki karede yazılıyor. Kare gelmezse aralık açık kalıyor.
- Kanıt: "marker never seen from the start of the test is a loss in the record" (skip).
- **Düzeltme:**
  - `_lastSeen` yerine `_lostSince`'i test başı (`Duration.zero`) ile başlatın. Hiç görülmezse `t > 1 s` olduğunda `markerLost(t: 0)` üretin.
  - `MotionTracker.finish(Duration end)` ekleyin; açık bir kayıp varsa `markerLost` olayını kapatsın. `TrackingController.end()` bunu çağırsın.

**Z4 — T9 kutu uzaklığı süzülmüyor ve "düştü" tek karede kilitleniyor**
(`motion_tracker.dart:314-331`)

- `boxOffset` ham pozlardan hesaplanıyor, T0 uygulanmıyor. `_boxLevel` hiç geri inmiyor.
- 6 cm kutu işaretçisi 3 m'de 20 px. Tek bir kötü kare, örneğin kutuyu bir an kapatan bir el ya da kutu sanılan yanlış bir algılama (Z6), `boxFallen` üretir. Böylece O2 [Ş] ✕ olur ve karar Kaldı. Task-criteria bunu "kamera ayrılmayı gördüyse sonuç kesindir" diye kesin sayıyor.
- Kanıt: "one noisy box frame (0,25 m off) is not 'fallen'" (skip).
- **Düzeltme:**
  - Kutu–robot uzaklığını da T0 medyanından geçirin.
  - Taban çizgisini ilk 0,2 s'nin medyanı alın.
  - `boxFallen` için eşik aşımı en az 0,3 s sürsün (Z1 ile aynı sabit).

**Z5 — Zemin çerçevesi ve başlangıç konumu tek bir ham kareden kuruluyor**
(`motion_tracker.dart:297`, `:303`, `FloorFrame.fromPose` `:163-168`)

- T0'a göre "tüm kamera konumları" süzülmeli. Oysa başlangıç konumu (`origin`) ilk görülen karenin süzülmemiş konumu.
- O kare bozuksa sonraki her konum o kadar kayar: hareket bulanıklığı, eli çekilen jüri, yanlış köşe gibi. T2, T3 ve T4 doğrudan etkilenir. Örneğin 0,80 m sınırında 6 cm'lik bir kayma kararı değiştirir.
- Kanıt: "the start position is filtered too: a bad first frame does not shift every later position" (skip).
- **Düzeltme:** Çerçeveyi ilk 0,2 s'nin (T0) medyan konumu ve ortalama eksenleriyle kurun. Daha iyisi, testin ilk T1-hareketsiz penceresinden kurun. Olaylar o ana kadar ham kareleri saklayıp sonra işlesin.

**Z6 — 1 bit hata düzeltmesi başka bir sözlükteki işaretçiyi `DICT_4X4_50` sanıyor**
(`aruco_dictionary.dart:10`, `:39-54`)

- Dağınık sahnedeki AprilTag 36h11 işaretçisi id 9 olarak bulunuyor. OpenCV'nin varsayılan ayarı (`errorCorrectionRate` 0,6 → 4×4_50'de 0 bit) aynı karede hiçbir şey bulmuyor.
- Rastgele bir desenin 0/1/2 id'lerinden birine 1 bit içinde düşme olasılığı 3·4·17/65536 ≈ %0,3. Tam eşleşmede bu oran %0,02.
- Robot kayıpken her kare tam taranıyor. Tek bir sahte "2", Z4 ile birlikte "kutu düştü" demek.
- Kanıt: `md8_detection_test.dart` "clutter … gives no DICT_4X4_50 marker" (skip).
- **Düzeltme:** `maxCorrectionBits = 0` yapın. Ya da 1 bit düzeltmeyi yalnız kenarlık tamamen koyuyken (`lightBorder == 0`) ve önceki karede aynı id yakınında görülmüşken kabul edin.

**Z7 — Küçük ve 45° dönmüş işaretçi kaçıyor (OpenCV buluyor)**
(`aruco_detector.dart:112`)

- 6 cm kutu işaretçisi 3 m'de, 45° dönük ve hafif bulanıkken piksel köşeli kabuk sekizgene dönüyor. En büyük iç dörtgen kabuğun 0,88'i kalıyor ve `0.9 * polygonArea(hull)` sınırı işaretçiyi atıyor.
- Kutu eğilince ya da robot öne yatınca kutu "belirsiz"e düşer.
- Kanıt: "6 cm box marker at 3 m rolled 45° (OpenCV finds it) is found" (skip).
- **Düzeltme:** Alan oranını kenar uzunluğuna göre gevşetin: kenar < 30 px için 0,8. Ya da oranı kaba dörtgenle değil, alt-piksel inceltmeden (`_refine`) sonraki dörtgenle karşılaştırın; o zaman 0,9 yeterli olur.

## Öneriler

- **Ö1** `motion_tracker.dart:392` — Pencere kapsama sınırı `markerLostAfter ~/ 4` olarak tanımlanmış. Bu iki kavramı birbirine bağlıyor. `SpecConfig.stillCoverageGap` gibi ayrı bir sabit kullanın.
- **Ö2** `motion_tracker.dart:395-402` — T1'deki "konum aralığı" çap (en büyük ikili uzaklık) olarak uygulanmış. Bu, eksen başına aralıktan sıkı. PO tanımı `task-criteria.md`'ye açıkça yazsın.
- **Ö3** `analysis_worker.dart:25-29`, `:127-132` — Isolate için `onError`/`onExit` dinlenmiyor. İşçi ölürse `_pending` hiç tamamlanmıyor ve analiz sessizce duruyor; S4 yalnız "İşaretçi görünmüyor" diyor. Çıkışta `_pending`'i `null` ile tamamlayın, işçiyi yeniden başlatın, bir hata durumu gösterin.
- **Ö4** `plugin_camera_service.dart:182` — `grayFromCameraImage` her karede UI isolate'inde çalışıyor; iOS'ta 1280×720 BGRA dönüşümü 30 fps'te yapılıyor. İşçi meşgul olduğu için atılacak karede bile çalışıyor. Dönüşümü tembel yapın (yalnız işçi boşken) ya da BGRA'yı isolate'e gönderin.
- **Ö5** `aruco_detector.dart:72`, `:144`, `:154`, `:179` — Her tam karede `labels`, `queue`, `integral` ve `dark` için ~13 MB ayrılıyor; bu GC baskısı yaratır. Tamponları `FrameAnalyzer` içinde tutup yeniden kullanın.
- **Ö6** `aruco_detector.dart:457-501` — `largestQuad` kabuk boyutunda O(n³). Ölçümler sorunsuz (31 ms), ama büyük, yuvarlak ve koyu nesnelerde süre büyür. n > 64 ise kabuğu Douglas–Peucker ile seyreltin.
- **Ö7** `frame_analyzer.dart:59` — Aynı id iki kez bulunursa ilk bulunan alınıyor. Önceki konuma en yakın olanı (ya da en büyüğünü) seçin.
- **Ö8** `tracking_controller.dart:113-120` — `end()` sonrasında gelen analiz sonucu izlemeye ekleniyor. `_active` değerini de denetleyin.
- **Ö9** `tracking_controller.dart:39` ve `:176-186`, `dashboard_screen.dart:80` — `MarkerFace.front`, işaretçi boyutları ve 65° görüş açısı sabit.
  - M5 bildirilmeden yan yüze takılırsa T4 yönü yanlış çıkar.
  - Görüş açısı hatası kameraya doğru hareketlerde mesafeyi aynı oranda bozar: %5 hata 1 m'de 5 cm eder.
  - MD-7'de kalibrasyon zorunlu olmalı; final sürümünde varsayılanla teste izin verilmemeli.
- **Ö10** `motion_tracker.dart:164` — "Yukarı" ekseni, başlangıçtaki işaretçinin y ekseninden alınıyor. Dengede duran robot başta α kadar eğikse, 1 m ilerlemede `heightOf` sin α m kayıyor; 8,6°'de bu 0,15 m eder ve T10 kamera yedeği sahte "düştü" verir. Mesafe hatası küçük (4°'de 0,3 cm, test). Başlangıç eğimini telemetriden düzeltin ya da T10 yedeğinde yüksekliği yatay yer değiştirmeye göre sınırlayın.
- **Ö11** `live_test_screen.dart:379-392`, `tracking_controller.dart:97-101` — Şeritte üç eksik var:
  - (a) Açık temada `#A15C00` üstünde `#14171A` kontrastı 3,47:1; 4,5:1'in altında. MD-6 şeridiyle aynı sorun.
  - (b) 14 sp metin 1,5 m'den okunmayabilir.
  - (c) Kare biçimi okunamadığında (`gray == null`) da "İşaretçi görünmüyor" yazılıyor. Bu durumda "Görüntü analizi yapılamıyor" gösterin.
- **Ö12** `motion_tracker.dart:318` — Kutu taban çizgisi, kutunun ilk görüldüğü andan alınıyor; test başı değil. Taban zamanını örnekle birlikte saklayın; MD-10 "test başında görülmedi" diyebilsin.
- **Ö13** `frame_analyzer.dart:51-55` — Robot pencerede bulunduğu sürece pencere dışındaki istasyon (ID 1) hiç aranmıyor. Her 15 karede bir tam tarama yapın (T6 doğrulaması için).
- **Ö14** `tracking_controller.dart:58-61` — `markerLost`, en yeni karenin zamanını en son analiz edilmiş karenin zamanıyla karşılaştırıyor. Telefonda analiz 0,5 s'yi aşarsa şerit titreyebilir. Manuel planda ölçülecek; gerekirse son görülme yerine son analiz edilmiş karenin zamanı kullanılsın.

## Sonuç

**Değişiklik gerekli.**

- Algılama ve poz isabeti kabul kriterinin (±5 cm) çok üstünde. En kötü değerler: 1,0 m'de 0,74 cm, köşede 0,18 px, 3 m'de durağan gürültü 3,6 mm.
- Z1–Z5, T tanımlarının ilkeye ("jüri Geçti derken Kaldı deme") ters düşen sıkı ya da eksik uygulamaları. MD-10 bunlar üstüne kurulacağı için şimdi düzeltilmeli.
- Z6 ve Z7 algılayıcıda küçük değişikliklerle çözülür.
- Tester'ın atlanan (`skip`) 7 testi düzeltmeden sonra açılmalı.
- Gerçek telefonda 1 m doğrulaması, 2–3 m'de titreşim ölçümü ve kare süresi ölçümü `docs/test-plans/MD-8-manual.md`'de.

## Developer yanıtı
- **Z1:** T0'a ikinci aşama eklendi. Süzülmüş konumda `SpecConfig.jumpRejectM` (0,10 m) üstü bir sıçrama `jumpRejectFor` (0,3 s) dolmadan kabul edilmez; bu süre boyunca son kabul edilen konum tutulur. Gerçek bir hareket 0,3 s sonra kabul edilir.
- **Z2:** T1 artık görünmeyen kareleri atlıyor. Sonuç yalnız şu durumlarda belirlenemez (`null`): pencerenin başı ya da sonu `stillCoverageGap` (0,25 s) içinde karşılanmıyorsa, görülen kareler arasında 1 s'den uzun boşluk varsa ya da 2'den az görülme varsa.
- **Z3:** Kayıp sayacı test başından başlıyor; hiç görülmeyen işaretçi `markerLost(t: 0)` üretiyor. `finish(end)` açık kaybı yazıp `trackingEnded` ekliyor; `TrackingController.end()` bunu çağırıyor.
- **Z4:** Kutu uzaklığı da medyandan geçiyor. Taban, ilk 0,2 s'nin medyanı (`boxBaselineAt`, Ö12). Uyarı ve düşme seviyesi, aşım 0,3 s sürünce yazılıyor; olay zamanı aşımın başı.
- **Z5:** Zemin çerçevesi ilk görülmeden sonraki 0,2 s'nin medyan konumu ve ortalama eksenleriyle kuruluyor. O ana kadarki kareler sonra sırayla işleniyor.
- **Z6:** `maxCorrectionBits = 0` (OpenCV varsayılanı gibi).
- **Z7:** Kenarı 30 px'ten küçük adaylarda alan oranı 0,8.
- **Öneriler:**
  - Ö1 ayrı sabit eklendi.
  - Ö3 isolate'in ölmesi `onExit`/`onError` ile algılanıyor (`isClosed`).
  - Ö7 aynı id iki kez bulunursa büyük olan seçiliyor.
  - Ö8 `end()` sonrası sonuçlar yok sayılıyor.
  - Ö11c kare biçimi okunamazsa "Görüntü analizi yapılamıyor" gösteriliyor.
  - Ö12 taban zamanı saklanıyor.
  - Ö13 15 karede bir tam tarama yapılıyor.
- **Ertelenenler:**
  - Ö2 tanımı PO `task-criteria.md`'ye yazacak (en büyük ikili uzaklık).
  - Ö4, Ö5, Ö6 ve Ö14 performans konuları; telefonda ölçümden sonra ele alınacak.
  - Ö9 kalibrasyon (MD-7, ayrı PR #10) ile çözülüyor.
  - Ö10 T10 kamera yedeği MD-10'da yatay yer değiştirmeyle sınırlanacak.
  - Ö11a/b: S4 her zaman koyu temada; şerit metni MD-9'da büyütülecek.

## Yeniden inceleme (`98a7b97..e2b23e5`)

- **İnceleyen:** Reviewer/Tester. Developer'dan ayrı alt ajan.
- **Yöntem:**
  - Developer'ın iki commit'i satır satır okundu.
  - Tester'ın 7 atlanan testi açıldı; onaylarda değişiklik yok, hepsi geçiyor.
  - Düzeltmelerin bozabileceği yerler için `md8_recheck_test.dart` eklendi (11 test). Bu testler başlangıç penceresini, sıçrama reddini (0,5–1 m/s, 15/8/4 fps), kutu taban penceresini ve `finish`'i kapsıyor.
- **CI `b87418e`:**
  - `flutter analyze` → "No issues found!"
  - `flutter test` → **+563 ~3: All tests passed!** Atlanan 3 test yeni bulgular Z8/Z9.
  - Bu atlanan testlerin kalacağı, kodun adım adım izlenmesiyle doğrulandı.

### Z1–Z7 durumu

| # | Durum | Not |
|---|---|---|
| Z1 | **Düzeldi** | İkinci aşama (`motion_tracker.dart:330-347`): 0,10 m'den büyük sıçrama 0,3 s dolmadan kabul edilmiyor; 0,10 m ve 0,3 s `SpecConfig`'te. 2 karelik sıçrama testi geçiyor. Gerçek hareket 15 fps'te 0,5 m/s ve 1 m/s'de etkilenmiyor (T2 gecikmesi 100–133 ms, yalnız medyanın 1 karelik gecikmesi). 8 fps'te de etkilenmiyor. 4 fps'te (meşgul işçi) basamaklanıyor (Ö15). |
| Z2 | **Düzeldi** | Görünmeyen kareler atlanıyor. Başlangıç/bitiş kapsaması ve 1 s'lik boşluk sınırı doğru. |
| Z3 | **Düzeldi** | Hiç görülmeyen işaretçi `markerLost(0)` üretiyor. `finish` açık kaybı yazıyor, kapalı kaybı tekrarlamıyor, sonrasında gelen kareleri yok sayıyor. `end()` bunu çağırıyor. |
| Z4 | **Düzeldi** | Kutu uzaklığı medyandan geçiyor. Taban ilk 0,2 s'nin medyanı; bozuk ilk kutu karesi tabanı bozmuyor. Seviye 0,3 s sürünce yazılıyor, olay zamanı aşımın başı. Gerçek düşme bulunuyor. |
| Z5 | **Düzeldi, ama yeni bir açık var (Z8)** | Çerçeve ilk 0,2 s'nin medyanıyla kuruluyor, kareler sonra sırayla işleniyor; zaman damgaları korunuyor. |
| Z6 | **Düzeldi** | `maxCorrectionBits = 0`. Dağınık sahnede id yok. |
| Z7 | **Düzeldi** | Küçük adayda oran 0,8. 6 cm / 3 m / 45° işaretçi bulunuyor; köşe < 0,6 px. Tam eşleşmeyle birlikte yanlış pozitif artışı görülmedi. |

### Yeni zorunlu bulgular

**Z8 — Bozuk ilk kare, sıçrama reddini kendine bağlıyor; başta sahte T2 üretiyor**
(`motion_tracker.dart:330-347`, `:223-229`)

- Başlangıç kareleri yeniden işlenirken ilk karenin medyanı tek bir kareden oluşuyor. Ondan önce kabul edilmiş bir konum olmadığı için (`_accepted == null`) o kare olduğu gibi kabul ediliyor.
- İlk kare 0,30 m bozuksa:
  - o karede `moveStarted` üretiliyor (d = 0,30 ≥ 0,10);
  - ardından gelen doğru konumlar "sıçrama" sayılıp 0,3 s boyunca 0,30 m'de tutuluyor.
- G4'te T2 → A4 sırası başta yanlış başlamış olur. Hareket başlamadan T2 olur, A4 beklemesi T2'den sonra sayılır; jüri lehine değil.
- Kanıt: `md8_recheck_test.dart` "a far-off first frame (0,30 m) gives no T2 and no shift" (skip).
- **Düzeltme:** Çerçeve kurulunca `_accepted = Point2(0, 0)` ve `_acceptedHeight = 0` yapın; başlangıç zaten medyan. Böylece ilk karenin sıçraması da 0,3 s kuralına girer.

**Z9 — `finish()` başlangıç tamponundaki kareleri atıyor**
(`motion_tracker.dart:252-260`, `:220`)

- Çerçeve, ilk görülmeden 0,2 s sonra gelen bir karede kuruluyor. O kareden önce test biterse ya da işaretçi hiç görülmezse, tampondaki kareler hiç `samples`'a geçmiyor.
- K4'e göre zaman damgalı ölçümler eksik kalıyor. Hiç görülmeyen işaretçide `samples` boş oluyor; test sonunda bir anlığına görülen robotun son konumu da kayboluyor.
- Kanıt: "tracking that ends inside the start window keeps its frames" ve "a marker never seen still leaves time-stamped (invisible) samples" (skip).
- **Düzeltme:** İki parça:
  - `finish` içinde tampon boş değilse, görülen kareler varsa onlarla `_floor = _buildFloor()` yapıp tamponu `_process` ile boşaltın.
  - Hiç görülme yoksa görünmeyen örnekleri doğrudan `samples`'a ekleyin. Görünmeyen kareler için tampon gerekmez; robot görülene kadar bunları hemen ekleyebilirsiniz.

### Yeni ve güncellenen öneriler

- **Ö3 (yarım)** — İşçinin ölümü artık algılanıyor (`isClosed`). Ama `TrackingController` bunu kullanmıyor: `analyze` → `null` "meşgul" sayılıyor (`tracking_controller.dart:126`). Analiz sessizce duruyor ve S4 "İşaretçi görünmüyor" diyor. Kapanmış işçiyi yeniden başlatın ya da "Görüntü analizi yapılamıyor" şeridini gösterin.
- **Ö15** `motion_tracker.dart:330-347` — Sıçrama sınırı kare aralığından bağımsız (0,10 m). Analiz 6,6 fps'in altına düşerse 0,5 m/s'lik gerçek hareket her karede "sıçrama" sayılıyor. 4 fps'te ölçülen: T2 0,55 s gecikiyor ve konum 25 cm geride basamaklanıyor; son konum doğru. Sınırı `jumpRejectM + vMax·Δt` (ör. vMax 1 m/s) yapın. Telefonda analiz hızı manuel planın 8. adımında ölçülecek.
- **Ö16** `motion_tracker.dart:230-246` — İlk 0,2 s'de `add`'in döndürdüğü geçici örnekler, saklanan örneklerden farklı bir çerçevede (ilk ham kare). Şu an kimse kullanmıyor; MD-9 canlı gösterimde kullanırsa sıçrar. Belgeleyin ya da konumu `null` döndürün.
- **Ö17** `motion_tracker.dart:362-365` — Taban penceresindeki geçici kutu farkı çift sayıda karenin üst ortancasını alıyor. Bozuk ilk kutu karesinde bir örnekte 0,197 m görünüyor. Olay üretilmiyor, yalnız örnekte görünüyor. Konumlardaki tek sayı kuralını burada da uygulayın.
- **Ö18** `analysis_worker.dart:43` — Isolate `SendPort`'unu göndermeden ölürse (`onExit` `null`), `await ready.future` sonsuza dek bekliyor ve `TrackingController._starting` hiç bitmiyor. `null` ya da `List` gelince `ready`'yi hatayla tamamlayın.
- **Ertelenenler:** Ö2, Ö4–Ö6, Ö9–Ö11a/b ve Ö14 için Developer'ın gerekçeleri kabul edildi.

### Karar

**Değişiklik gerekli.**
- Z1–Z7 düzeldi.
- Yeni iki zorunlu bulgu var (Z8, Z9). İkisi de küçük ve yerel değişikliklerle çözülür.
- Madde `Geliştiriliyor`'da kalıyor. Düzeltmeden sonra `md8_recheck_test.dart`'taki 3 atlanan test açılmalı.

## Developer yanıtı (2)
- **Z8:** Başlangıç penceresi yeniden işlenirken sıçrama süzgeci (0, 0)'dan başlıyor; başlangıç zaten medyan olduğundan ilk bozuk kare tek başına kabul edilmiyor.
- **Z9:**
  - İşaretçi ilk kez görülmeden önceki kareler hemen görünmez örnek olarak yazılıyor.
  - `finish()` tampondaki kareleri de işliyor (0,2 s dolmamış olsa bile).
- **Ö3:**
  - `AnalyzerHandle.isAlive` eklendi.
  - Ölen işçi yeniden başlatılıyor. 3 denemeden sonra S4'te "Görüntü analizi yapılamıyor" gösteriliyor; yeni bir test sayacı sıfırlıyor.
- **Ö18:** İşçinin hazır olması için 5 s zaman aşımı var; aşılırsa bir sonraki karede yeniden deneniyor.
- **Ertelenenler:**
  - Ö15 (kare aralığına göre sıçrama sınırı) ve Ö16, Ö17 telefon ölçümünden sonra ele alınacak. Yeni testlerde sonuçlar doğru çıkıyor, yalnız gecikme var.
