# İnceleme: MD-4 Canlı şarj ve eğim paneli (PR #6)

- **İnceleyen:** Reviewer rolü (Developer'dan ayrı alt ajan)
- **İncelenen commit:** `0dbb79f` (`feature/MD-4-live-panel`)
- **Kapsam:** `app/lib/features/dashboard/*` (`dashboard_screen.dart`, `live_panel_state.dart`, `live_status_card.dart`, `tilt_gauge.dart`), `robot_link_controller.dart` (`now` getter), `clock_sync.dart` (yalnız yorum), Developer testleri (`test/features/dashboard_screen_test.dart`, `live_panel_state_test.dart`)
- **Ölçüt:** `docs/backlog.md` MD-4 kabul kriterleri, `docs/design/screens/s2-dashboard.md` madde 1–2, `docs/design/tokens.md`, ADR-006/007/008, `SpecConfig`
- **Karar:** **Değişiklik gerekli** — 1 zorunlu bulgu (Z1, büyük yazı boyutunda bağlantı rozeti taşıyor; küçük düzeltme). Kalan her şey kriterlere uygun; 8 öneri. (Talimat gereği `docs/backlog.md`'ye dokunulmadı; durum PO/Developer tarafından `Geliştiriliyor`'a alınmalı.)

## Kontrol listesi

| # | Madde | Sonuç |
|---|---|---|
| a | Bayat veri mantığı | `LivePanelState.from` bayatlığı `now − lastTelemetryAt > SpecConfig.linkLostAfter` ile hesaplıyor (`live_panel_state.dart:24-26`) — "Koptu" ile **aynı sabit, aynı kesin büyüktür, aynı saat** (`link_monitor.dart:132`, denetleyicinin `_now`'u; yeni `now` getter'ı bunu UI'a açıyor, `robot_link_controller.dart:69`). Kart yalnız denetleyici bildirdiğinde yeniden çiziliyor; bayatlığa geçişte bildirimi, aynı tikte "Zayıf → Koptu" durum değişikliği veriyor (100 ms `statusTick`). Yani gri kart ve "Koptu" rozeti **aynı karede** görünüyor; gecikme en fazla 1 tik (≤ 100 ms, son veriden 2,0–2,1 s). Tester bunu ekranda 2000 ms (canlı) / 2001 ms (bayat, "Koptu" ile aynı anda) sınırında doğruladı. Bağımlılık örtük (bkz. Ö1). |
| b | Yeniden bağlanma | Kısa kopmada `_lastTelemetry` korunuyor, yeni soketten ilk telemetride kart canlanıyor; `seq` devam ediyor, kayıp sayısı doğru. Kullanıcı yeni oturum açınca (`connect`) eski değerler siliniyor → "—". Ana Panel yalnız "Bağlı" iken açılabildiği ve "Bağlantıyı kes" S1'de olduğu için, kullanıcı kesişinde (zamanlayıcılar durunca bildirim gelmeyen durum) kart görünmüyor. |
| c | Bayat "Şarj oluyor" asla gösterilmez | `charging: telemetry.charging && !stale` (`live_panel_state.dart:44`) ve gösterge yalnız `state.charging` ile çiziliyor (`live_status_card.dart:86`). Bayatlık ile aynı yeniden çizimde kalkıyor; Tester 10 s kesintide her 100 ms tikte doğruladı. Uyarı (`tiltWarning`) da bayatken kapalı. **Uygun.** |
| d | Eğim eşiği | `SpecConfig.tiltWarningDeg` kullanılıyor (`live_panel_state.dart:47`, `live_status_card.dart:119, 129`), kesin büyüktür: 10,0 uyarı yok, 10,1 uyarı. Dashboard dosyalarında başka şartname sayısı yok. Tek istisna `TiltGauge`'un `warningDeg = 10` varsayılanı (`tilt_gauge.dart:16`) — kart değeri geçirdiği için davranışı etkilemiyor (Ö4). `range = 30` tasarım değeri (s2), şartname eşiği değil. |
| e | Gösterge matematiği | `needleAngle = clamp(tilt, ±range) / range · π/2` (`tilt_gauge.dart:31-34`): 0° dik, +30° sağ uç, −30° sol uç; ±90° uca kenetleniyor, sayı kenetlenmiyor (doğru: gerçek değer görünür). Bölge yayı `±needleAngle(warningDeg)` ile simetrik. `shouldRepaint` bölge açısını karşılaştırmıyor (Ö5, etkisiz). NaN/∞ JSON'dan gelemez. Pil `clamp(0, 100)`. |
| f | Erişilebilirlik | Durumlar renge bağlı değil: bayat = simge + "Bağlantı yok – son bilinen değerler"; şarj = şimşek + metin; eğim uyarısı = ⚠ + "10° üzeri". Gösterge `Semantics(container, label)` ile okunuyor. Kontrast (kart zemini `surfaceAlt` üzerinde): muted açık 5,44 / koyu 6,47; warning 4,71 / 8,89; success 4,83 / 8,10 — hepsi ≥ 4,5. **Bölge yayı** (`success` %35 alfa) açıkta 1,62:1, koyuda 2,14:1 — grafik öğe için 3:1'in altında (Ö3; bilgi metin/simgeyle de verildiği için zorunlu değil). |
| g | Büyük yazı / küçük ekran | Kart: rakamlar `FittedBox` ile, etiketler `Flexible`/sarma ile 2,0× yazıda 320×568'de taşmıyor (gerçek Roboto ile test edildi). **Rozet taşıyor** (Z1). |
| h | Koyu tema | Token'lar doğru eşlenmiş (`surfaceContainerHighest = surfaceAlt`, `onSurfaceVariant = muted`); koyu temada bayat değerler 6,47:1. |
| i | Yeniden çizim / performans | `ListenableBuilder` her bildirimde tüm `ListView`'i kuruyor: telemetri (1 Hz) + pong (1 Hz) + durum değişiklikleri ≈ 2–3 kez/s; küçük ağaç, sorun değil. `CustomPainter.shouldRepaint` gereksiz boyamayı önlüyor. `_onFrame` → `notifyListeners()` eşzamanlı; değer bir sonraki karede (≈ 16 ms) ekranda. **200 ms kriteri gerçekçi** ve uygulama tarafında rahat sağlanıyor; ölçüm "uygulamaya varıştan ekrana" kadar — ağ gecikmesi kapsam dışı (kriter metniyle tutarlı). |
| j | Mimari | ADR-006 (`material_ui`) ve ADR-007'ye uygun; biçimlendirme ve eşikler saf Dart `LivePanelState`'te, UI'da iş mantığı yok. `controller.now` build içinde okunuyor — kabul edilebilir (saat enjekte). |
| k | Testler zayıfladı mı? | Hayır. Yalnız ekleme (`git diff --numstat`: test dosyalarında 0 silme); MD-3 testlerinde "Ana Panel" beklentisi aynen geçiyor. Developer testleri anlamlı (sınırlar `live_panel_state_test`'te). Eksik: büyük yazı ve gerçek font genişliği (Tester ekledi). |
| l | Güvenlik | Yeni ağ girdisi yok; robot verisi zaten adaptörde doğrulanıyor. |

## Zorunlu bulgular

**Z1 — Bağlantı rozeti büyük yazı boyutunda taşıyor** (`app/lib/features/dashboard/dashboard_screen.dart:49-58`)
Rozet `Row(mainAxisSize: min)` içinde esnek olmayan bir `Text`. 320 dp genişlikte, sistem yazı boyutu 2,0× iken "Zayıf – veri gecikiyor" etiketi **78 px taşıyor** (gerçek Roboto ölçüleriyle; debug'da sarı-siyah şerit, release'te metin kesiliyor). Android 14+ yazı ölçeğini 2,0'a kadar açıyor; kesilen şey tam da kullanıcının görmesi gereken bağlantı uyarısı. 1,3× yazıda sorun yok. Düzeltme: `Text`'i `Flexible` ile sarmak (satır kırılabilir) ya da rozeti `Wrap`/`Expanded` ile kurmak.
Kanıt: CI `4d6a158` — `md4_readability_test.dart: MD-4 K4: light/dark, text x2.0 on 320x568, weak link [E]` → `A RenderFlex overflowed by 78 pixels on the right.` Test şimdi `skip: true` ile bekliyor; düzeltmeyle birlikte `skip` kaldırılmalı.

## Öneriler

**Ö1 — Bayatlık yeniden çizimi örtük olarak durum değişikliğine bağlı** (`dashboard_screen.dart:31-35`, `robot_link_controller.dart:277-283`)
Kart, bayatlığı yalnız bir bildirim geldiğinde yeniden hesaplıyor; bu bildirim bugün "Zayıf → Koptu" geçişinden geliyor. İleride durum hesaplaması değişirse (ör. "Koptu" eşiği farklı bir sabite bağlanırsa, durum zaten "Koptu" iken yeniden bağlanma sonrası) kart bayatlamayı kaçırabilir. Öneri: kısa bir yorumla bu bağımlılığı yazmak ya da bayatlığı `controller.status == LinkStatus.lost || ...` ile durumdan türetmek; Tester'ın 2000/2001 ms ekran testi bunu korur.

**Ö2 — Veri yokken "son bilinen değerler" yanıltıcı** (`live_status_card.dart:65`)
Hiç telemetri gelmemişken de "Bağlantı yok – son bilinen değerler" yazıyor ama değerler "—". Öneri: `batteryPercent == null` iken yalnız "Bağlantı yok" / "Veri bekleniyor".

**Ö3 — Göstergedeki normal bölge yayı neredeyse görünmüyor** (`live_status_card.dart:118`)
`success.withValues(alpha: 0.35)` kart zemininde açık temada 1,62:1, koyu temada 2,14:1 (WCAG 1.4.11 grafik öğe: 3:1). 1,5 m'den bölge seçilemez. Öneri: tam opak `success` ya da `outline` tonunda ayrı bir yay; iz rengi (`outlineVariant`) ile de ayrışmalı.

**Ö4 — `TiltGauge` varsayılanlarında şartname sayısı** (`tilt_gauge.dart:16`)
`warningDeg = 10` varsayılanı `SpecConfig.tiltWarningDeg`'in kopyası. Parametreyi zorunlu yapmak ya da varsayılanı `SpecConfig.tiltWarningDeg` yapmak CLAUDE.md kuralıyla tam uyumlu olur.

**Ö5 — `shouldRepaint` bölge açısını karşılaştırmıyor** (`tilt_gauge.dart:112-116`)
`zoneHalfAngle` değişirse yeniden boyanmaz. Bugün sabit olduğu için etkisiz; bir satırlık ekleme.

**Ö6 — Gösterge erişilebilirlik etiketi kendi biçimlendirmesini yapıyor** (`tilt_gauge.dart:43`)
`formatTilt` yerine `toStringAsFixed(1)` kullanılıyor: −0,04° ekranda "0,0°", ekran okuyucuda "-0,0 derece". Ayrıca bayatken etiket "bağlantı yok" demiyor. Öneri: `formatTilt` ve bayatlık bilgisini etikete eklemek.

**Ö7 — Rakam kalınlığı token'dan farklı** (`live_status_card.dart:26`)
Token "metric" 600; kod 700. Okunurluğa katkısı var, bilinçliyse `tokens.md`'ye not düşülmeli.

**Ö8 — Eşik etiketi ondalığı yutuyor** (`live_status_card.dart:129`)
`toStringAsFixed(0)`: eşik ileride 7,5° olursa "8° üzeri" yazar. `formatTilt`'e benzer bir biçimlendirici yeterli.

## Developer yanıtı
- **Z1 giderildi:** Rozet metni `Flexible` içinde; 320 dp + 2,0× yazıda taşma yok. Skip'li Z1 testi açıldı.
- **Ö2:** Veri hiç gelmemişse etiket "Veri bekleniyor".
- **Ö3:** Normal bölge yayı tam `success` rengiyle (≥ 3:1).
- **Ö4:** `TiltGauge.warningDeg` zorunlu parametre; varsayılan sayı yok.
- **Ö5:** `shouldRepaint` bölge açısını da karşılaştırıyor.
- **Ö7:** Rakam kalınlığı token'daki 600.
- **Ö8:** Eşik etiketi ondalığı koruyor (10 → "10", 7,5 → "7,5").
- **Ö1, Ö6:** bırakıldı (Ö1 bugün doğru çalışıyor ve testle korunuyor; Ö6 erişilebilirlik etiketine bayat durumu eklemek MD-5'te S2 yenilenirken).
