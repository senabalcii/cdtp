# Test Raporu: MD-5 Görev seçimi ve test akışı (PR #7)

- **Test eden:** Tester rolü (Developer'dan ayrı alt ajan; testler kabul kriterlerinden, tasarımdan ve `docs/task-criteria.md` v2.4'ten bağımsız türetildi)
- **Test edilen kod:** `cf0c074` (Developer'ın son commit'i) + Tester testleri
- **Ortam:** GitHub Actions `app.yml` (ubuntu-latest, Flutter stable). Bulut çalışma alanında Flutter çalışmadığı için kanıt CI çıktısıdır. Yerleşim testleri Flutter SDK'daki **gerçek Roboto** ile koşuyor (`md4_harness.dart` `loadRoboto`).
- **Tester'ın eklediği dosyalar** (`app/test/acceptance/`):
  - `md5_harness.dart` — sahte robotlu S2 (görev seçimi, kalibrasyon durumu, zaman damgalı kayıt casusu), 1 Hz telemetriyle zaman ilerletme, bağımsız `mm:ss.d` hesabı
  - `md5_selection_test.dart` — K1, K2, K6, K8
  - `md5_test_run_test.dart` — K3, K4, K5 + uç durumlar (kopma, çift dokunuş, çift bitiş, zamanlayıcı sızıntısı)
  - `md5_criteria_test.dart` — K7
  - `md5_layout_test.dart` — büyük yazı / küçük ekran (S2, S2b, S4), sayaç boyutu, dokunma hedefleri
- **Sonuç (CI `7345901`):** `flutter analyze` → "No issues found!", `flutter test` → **+348: All tests passed!** (öncesi 280; MD-5 Tester testleri **68**, hepsi geçti, atlanan yok). Entegrasyon (gerçek sahte robot): `Koptu 2038 ms after last data, Bağlı 403 ms after restart`.
- **Karar:** Otomatik testlerde K1–K8'in hepsi **geçti**; ürün hatası bulunmadı, `skip`'li test yok. K3/K4'ün kamera kısmı MD-6'ya bağlı (yalnız arayüz ve yer tutucu doğrulandı). İnceleme **Z1** (S4'te ekran açık tutulmuyor) widget testiyle görülemez; gerçek telefonda manuel planın 6. adımında doğrulanmalı. **Birleştirilmedi**: Z1 açık ve manuel test bekliyor (`docs/test-plans/MD-5-manual.md`).

## Kriter → test → sonuç

| Kabul kriteri | Test(ler) | Sonuç |
|---|---|---|
| **K1** Dört görev; başarı metriği seçim ekranında yazılı | `md5_selection_test` "S2 shows the four tasks…": dört kart G1→G4 sırasıyla, başlık + tasarımdaki metin birebir (`≥ 30 s düşmeden dengede`, `Yön doğru · 0,80–1,20 m · sonra ≥ 3 s dur`, `İstasyona varıştan sonra şarj ≤ 5 s`, `Hedefte 5 s bekle · istasyona yerleş · şarj ≤ 5 s`; tire çevresindeki boşluk farkı yok sayıldı). "selection is single choice": ekran okuyucuda tek kart `selected` | **Geçti** |
| **K2** Robot bağlı değilse Başlat pasif, neden yazılı | Hiç bağlanmamış; soket açık ama telemetri yok; bağlı → **> 2 s veri yok** → pasif ("Robot bağlı değil"), pasif düğmeye dokunmak test açmıyor, veri dönünce etkin; S2b'deki "Bu görevle testi başlat" da aynı nedenle pasif | **Geçti** |
| **K3** Başlat anında zaman damgası alınır, kamera kaydı başlar | `md5_test_run_test`: `TestRun.startedAt` = basma anı; kayıt arayüzü (`TestRecorder.start`) **aynı anda, bir kez, aynı `TestRun` ile** çağrılıyor; kalibrasyon durumu kayda yazılıyor; 40 ms arayla çift dokunuş tek test açıyor, hata yok. Bitişte `stop` bir kez, bitmiş `TestRun` ile | **Geçti** (kayıt arayüzü). Gerçek kamera kaydı → MD-6 |
| **K4** Sayaç (0,1 s), canlı şarj/eğim, kamera önizlemesi | Sayaç 2,5 s boyunca her 0,1 s'de bir artıyor, her adımda bağımsız hesapla aynı; kesiliyor, yuvarlanmıyor (2,599 s → `00:02.5`); 65 s → `01:05.x`, 300 s → `05:00.x` (1 Hz veriyle, şerit yok). S4'te `82 %`/`-1,8°` → yeni telemetride `64 %`/`-12,3°`. `KAYIT` satırı ve ≥ 200 dp kamera alanı var | **Geçti** (önizleme yer tutucu; gerçek görüntü → MD-6). Ekranın açık kalması → inceleme **Z1**, manuel |
| **K5** "Testi Bitir" yanlışlıkla basılmaya karşı korumalı | Dokunma ve 0,95 s basma bitirmiyor, çubuk sıfırlanıyor; iki 0,6 s basış toplanmıyor; ≥ 1,0 s (1,0 s'yi aşan ilk kare) bitiriyor; 3 s basılı tutmak tek bitiş; geri (`maybePop`) S4'ten çıkarmıyor; ekran okuyucu: etiket "Testi Bitir… basılı tutun", **uzun basma eylemi bitiriyor**, düz dokunma eylemi yok | **Geçti** |
| **K6** Robot Yönlendirmesi'nde beklenen yön seçilir, rapora yazılır | Varsayılan yok (seçim boş, "Beklenen yönü seçin"); İleri ve Geri ayrı ayrı: başlangıç ve bitiş `TestRun.direction` doğru, S4 başlığı `Robot Yönlendirmesi · İleri/Geri`; G1'de daha önce seçilmiş yön kayda geçmiyor; S2b'de seçilen yön S2'de seçili | **Geçti** (rapor = `TestRun`; rapor ekranı MD-11) |
| **K7** S2b: kriterler, eşikler, kaynaklar, etiketler `spec_config.dart`'tan | `md5_criteria_test`: `SpecConfig`'in 19 değeri `task-criteria.md` v2.4 ile aynı; katalog her görevde ad + eşik + etiket + sıra belgeyle birebir (G1 1, G2 3, G3 3 [U-Ş-U], G4 A4→A5), her kriterin kaynağı dolu, zaman aşımı metinleri (32 s / 60 s / 60 s / 300 s), G4'te "20 cm" uyarısı, ortak şartlarda 45°, 20 cm, 2 s, 1 s, SHA-256. Ekranda dört sekmenin her biri: başlık, modül/madde, G2'de yön seçici, her kriter kartında eşik ve etiket, ekrandaki sıra, ortak şartlar, zaman aşımı satırı, "Bilgi olarak raporlanır…". Sekme değiştirip başlatınca gösterilen görev başlıyor; S2b'deki Başlat gösterilen görevin kapısına uyuyor | **Geçti** |
| **K8** Kalibrasyon yokken yalnız Statik Denge başlar; diğerlerinde neden yazılı | Kalibrasyon yok: G1 etkin + "kamera ölçümleri raporda yer almayacak" notu; G2 (yön seçilse bile), G3, G4 pasif, "Kalibrasyon gerekli". İstasyon noktası yok: G3/G4 "Kalibrasyonda istasyon noktası gerekli". Tam kalibrasyon: dördü de etkin. Kalibrasyon sonradan gelince (MD-7 yolu) kapı açılıyor | **Geçti** |
| Büyük yazı / küçük ekran | `md5_layout_test`: 320×568, yazı 2,0×, açık + koyu; S2 dört durum (görev yok, G1 + not, G2 + yön, G3 istasyonsuz), S2b dört sekme, S4 (G2 başlığı, eğim uyarısı, kopma şeridi) baştan sona kaydırıldı: **taşma yok**, Başlat/Bitir ekran içinde. Sayaç 1,0× yazıda tam 56 sp, 2,0×'te ≥ 56 sp | **Geçti** |
| Dokunma hedefleri | Android 48 dp ve etiketli hedef kuralı: S2 (G2 seçili), S2b, S4 | **Geçti** |
| Uç durumlar | Test sırasında kopma: şerit + "Koptu", sayaç doğru sürüyor, veri dönünce şerit kalkıyor, kopukken bitirme çalışıyor ve S2'de Başlat pasif; ikinci test `00:00.0`'dan ve yeni zaman damgasıyla başlıyor; bitişten sonra sayaç bildirimi yok, iki kez bitirmek ilk bitişi koruyor; test sürerken oturum ya da S2 kapanınca bekleyen zamanlayıcı/hata yok | **Geçti** |
| Gerileme (MD-1, 3, 4, 16, 17) | Tüm mevcut testler + entegrasyon | **Geçti** |

## CI geçmişi (Tester commit'leri)
| Commit | Sonuç | Not |
|---|---|---|
| `fd9d820` | analyze: 7 sorun | `material_ui` semantik türlerini dışa aktarmıyor → testte `package:flutter/semantics.dart` |
| `546a722` | +326 −22 | Test altyapısı: tembel `ListView`'de görünmeyen kart (`ensureVisible` yerine kaydırma), yeni rotanın ilk karesi sahne dışı, sıra karşılaştırmasında kaydırma farkı, 1,0 s sınırı (tamamlanma 1,0 s'yi aşan karede). Ürün hatası değil |
| `e59a7b9` | +346 −2 | S4 büyük yazı testinde şerit listenin en üstünde, liste sonuna kaydırılmışken aranıyordu (test hatası) |
| `7345901` | **+348, analyze temiz** | — |

## Notlar
- Basılı tutma, `AnimationController` 1,0 s'yi **aştığı** ilk karede tamamlanıyor (gerçekte ≈ 1,016 s). Kriter açısından doğru; testler 0,95 s (bitmez) ve 1,02 s (biter) ile sınırı sarıyor.
- Sonuç bildirimi 4 s boyunca Başlat düğmesini örtüyor; ikinci test testi bu yüzden 6 s bekliyor (inceleme Ö3).
- Bir sonraki G2 testinde önceki yön seçili kalıyor (inceleme Ö4) — kriter "seçilir" dediği için kaldı sayılmadı.
- Otomatik bitiş (G1 32 s) ve zaman aşımları henüz yok (MD-13/MD-10); S2b bunları yazıyor (inceleme Ö11).

## Yeniden kontrol (Developer düzeltmeleri `d362983`)
- `md5_recheck_test.dart` (12 test) eklendi; ilk 68 MD-5 testi değişmeden geçiyor. CI `68b0742`: analyze temiz, **+358: All tests passed!**
- **Z1 (ekran açık):** S4 açılınca açık tutma bir kez açılıyor, 90 s boyunca ve bağlantı kopukken açık kalıyor, bitişte ve ekranlar kapanınca bırakılıyor → **Geçti** (otomatik). Gerçek telefonda kontrol: manuel plan adım 6.
- **Ö3, Ö4, Ö6, Ö13** düzeltmeleri yeniden test edildi → **Geçti**. Ö3: bildirim Başlat'ı örtmüyor, yeni test hemen açılıyor. Ö4: her G2 testinde yön yeniden isteniyor. Ö6: geçersiz `TestRun` reddediliyor. Ö13: etiket "1 saniye"; çoklu dokunuş süreyi yeniden başlatmıyor, bütün parmaklar kalkınca çubuk sıfırlanıyor.
- Ara başarısız koşular (`f692349`, `5071f48`) testteki hatalardan kaynaklandı (bağlantı beslenmiyordu, SnackBar kutusu kenar boşluğunu da kapsıyor). Bu sırada küçük bir bulgu çıktı: 2,0× yazıda bildirim, "Robot bağlı değil" satırının üstüne 17,5 dp biniyor (inceleme Ö14, engel değil).
- **Sonuç:** Otomatik testlerde K1–K8 ve Z1 geçti. Kalan tek iş manuel plan (`docs/test-plans/MD-5-manual.md`) ve Sena'nın onayı. **Birleştirilmedi.**
