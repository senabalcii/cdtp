# Test Raporu: MD-4 Canlı şarj ve eğim paneli (PR #6)

- **Test eden:** Tester rolü (Developer'dan ayrı alt ajan; testler kabul kriterlerinden bağımsız türetildi)
- **Test edilen kod:** `0dbb79f` (Developer'ın son commit'i) + Tester testleri
- **Ortam:** GitHub Actions `app.yml` (ubuntu-latest, Flutter 3.50.1 stable). Bulut çalışma alanında Flutter çalışmadığı için kanıt CI kontrol çıktısı ve ek açıklamalarıdır. Yerleşim testleri Flutter SDK'daki **gerçek Roboto** fontuyla koşuyor (varsayılan test fontu her harfi 1 em genişlikte çizdiği için taşmaları abartır).
- **Tester'ın eklediği dosyalar** (`app/test/acceptance/`):
  - `md4_harness.dart` — sahte robotlu S2 kurulumu, yazı ölçeği/ekran boyutu, kontrast hesabı, Roboto yükleyici
  - `md4_live_values_test.dart` — K1
  - `md4_tilt_gauge_test.dart` — K2 (+ eğim uyarı eşiği)
  - `md4_stale_test.dart` — K3
  - `md4_readability_test.dart` — K4 (otomatik kısım)
- **Sonuç (CI `3e6a656`):** `flutter analyze` → "No issues found!", `flutter test` → **+234 ~2: All tests passed!** (MD-4 Tester testleri: 30 geçti, 2 atlandı = inceleme **Z1**). Entegrasyon: `Koptu 2037 ms after last data, Bağlı 421 ms after restart`.
- **Karar:** K1, K2, K3 **geçti**. K4: yazı boyutu ve küçük ekran kısmı geçti, **sistem yazısı 2,0×'te bağlantı rozeti taşıyor → kaldı** (inceleme Z1; test `skip` ile bekliyor). 1,5 m okunurluk gerçek telefonda doğrulanmalı: `docs/test-plans/MD-4-manual.md`. **Birleştirilmedi** (Z1 açık; talimat gereği birleştirme Sena'da). `docs/backlog.md`'ye dokunulmadı — Z1 için `MD-BUG` kaydı ve durum değişikliği PO'ya bırakıldı.

## Kriter → test → sonuç

| Kabul kriteri | Test(ler) | Sonuç | Kanıt |
|---|---|---|---|
| **K1** Pil %, "Şarj oluyor" ve eğim (derece, 1 ondalık) her yeni telemetride ≤ 200 ms içinde güncellenir | `md4_live_values_test`: 6 ardışık telemetride her birinde gönderimden ekrana geçen sahte süre ≤ 200 ms ve değerler doğru (`82 %`/`-1,8°`, `0,04 → 0,0°`, `-0,04 → 0,0°` (eksi sıfır yok), `7,26 → 7,3°`, `-29,96 → -30,0°`, `0 %`); şarj `true → false → true` göstergeyi açıp kapatıyor; pil 130 → `100 %`, −5 → `0 %`; biçim her zaman `^-?\d+,\d°$`. Yeniden bağlanma: soket düşüp 0,6 s sonra yeni sokette `seq 2` → `70 %`, `3,3°`, şarj, bayat değil; 3 s kesinti sonrası `seq 5` → canlı, `64 %`, `-4,4°`, kayıp `seq` = 3 | **Geçti** | CI `3e6a656` |
| **K2** Eğim görsel bir göstergeyle de gösterilir | `md4_tilt_gauge_test`: göstergenin boyacısı kayıt tuvaline çizdirildi — veri yokken ibre yok; 0° dik; +15° sağa, −15° sola; **±90° ibre ±30° ile birebir aynı** (uca kenetli, yatay), sayı `-90,0°` kenetlenmiyor, hata yok. Uyarı eşiği ekranda: **±10,0 → uyarı yok, ±10,1 → turuncu + ⚠ + "10° üzeri"**, 9,9 → yok; eşik `SpecConfig.tiltWarningDeg`. Semantik etiket: "Eğim göstergesi, veri yok" / "Eğim göstergesi, -10,1 derece" | **Geçti** | CI `3e6a656` |
| **K3** Veri bayatsa (> 2 s) değerler gri ve "bağlantı yok" etiketli | `md4_stale_test`: saf durum 2000 ms canlı / 2001 ms bayat (şarj ve uyarı da kapanıyor), eşik `SpecConfig.linkLostAfter`. **Ekranda** (çerçeve durum tikine göre 99 ms kaydırılarak): +2000 ms canlı ve "Şarj oluyor" görünür; **+2001 ms bayat**, aynı karede rozet "Koptu". Tike denk gelen çerçevede +2000 ms canlı, +2100 ms bayat. Bayatken: son değer (`82 %`) `muted` renkte + simge + "Bağlantı yok…", şarj ve eğim uyarısı yok; 10 s kesinti boyunca her 100 ms'de "Şarj oluyor" görünmüyor; veri hiç yokken "—". Kontrast (kart zemini): bayat değerler ve etiket açık 5,44, koyu 6,47; uyarı rengi açık 4,71 — hepsi ≥ 4,5 | **Geçti** | CI `3e6a656` |
| **K4** Ekran 1,5 m uzaktan okunabilir büyüklükte (tasarımda doğrulanır) | `md4_readability_test` (gerçek Roboto): pil ve eğim 36 sp (token "metric"); en geniş değerler (`100 %`, `-29,9°`) 320 ve 360 dp genişlikte `FittedBox` ile ≥ %90 boyutta kalıyor; 320×568, yazı 2,0×, açık + koyu: veri yokken, canlı + şarj + uyarı ve bayat ("Koptu") durumlarında taşma yok, değerler ekran içinde; "Zayıf" durumunda 1,3× yazıda taşma yok | **Geçti** | CI `3e6a656` |
| K4 (devam) — 2,0× yazıda "Zayıf" durumu | "text x2.0 on 320x568, weak link [Z1]" (açık + koyu) | **Kaldı** → `skip` (inceleme **Z1**) | CI `4d6a158` (skip'siz): `A RenderFlex overflowed by 78 pixels on the right.` (`md4_readability_test.dart:105`), +232 −2 |
| K4 (devam) — 1,5 m'den gerçek okuma | Manuel: `docs/test-plans/MD-4-manual.md` (7 adım, açık/koyu tema, en büyük yazı, parlak ortam) | **Bekliyor** (Sena, gerçek telefon) | — |
| Gerileme — MD-1, MD-3, MD-16, MD-17 | Tüm mevcut testler + 3 entegrasyon testi (gerçek sahte robot) | **Geçti** | CI `3e6a656` |

## CI geçmişi (Tester commit'leri)
| Commit | Sonuç | Not |
|---|---|---|
| `1faa2b6` | +223 −3 | Yerleşim testleri varsayılan test fontuyla: her durumda taşma (test fontu abartıyor) → testler gerçek Roboto'ya geçirildi |
| `4d6a158` | +232 −2 | Gerçek Roboto ile yalnız 2,0× "Zayıf" rozeti 78 px taşıyor (gerçek hata, Z1) |
| `3e6a656` | **+234 ~2, analyze temiz** | Z1 testi `skip`; 1,3× "Zayıf" testi eklendi |

## Notlar
- 200 ms ölçümü, telemetrinin uygulamaya vardığı andan ekrana yansımasına kadardır (sahte saatte iki kare: 0 ms). Gerçek ağ gecikmesi kriter dışı; gerçek cihazda gözle kontrol manuel planın 1. adımında.
- Bayatlığa geçiş, denetleyicinin 100 ms durum tikine bağlı: gerçekte gri kart son veriden 2,0–2,1 s sonra görünür, "Koptu" ile aynı anda (inceleme Ö1).
- Gösterge "normal bölge" yayının kontrastı düşük (açık 1,62:1, koyu 2,14:1) — kriter dışı, inceleme Ö3.
- Z1 düzeltilince `md4_readability_test.dart` içindeki `skip: true` kaldırılmalı.
