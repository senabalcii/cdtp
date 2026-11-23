# Test Raporu – MD-1 Proje iskeleti ve şartname yapılandırması

- **PR:** #2 (`feature/MD-1-app-skeleton`)
- **Test edilen commit:** `b5e76c2` (Developer'ın `6c06c50`'ı + Tester testleri)
- **Ortam:** GitHub Actions, `ubuntu-latest`, Flutter stable (bulut çalışma ortamı Flutter SDK indiremediği için testler yalnız CI'da koşuldu)
- **Sonuç:** **4/4 kriter geçti.** Birleşme, inceleme raporundaki zorunlu bulgu (`__pycache__`) giderilene kadar bekliyor.

## Eklenen testler (kriterlerden bağımsız türetildi)
| Dosya | İçerik |
|---|---|
| `app/test/acceptance/md1_spec_config_test.dart` | Şartname değerleri; 1 Hz ↔ periyot tutarlılığı; `telemetryPeriod < linkWeakAfter < linkLostAfter`; mesafe sınırları −1 / 0 / 0,79 / 0,799 / **0,8** / 0,81 / 1,0 / 1,19 / **1,2** / 1,201 / 1,21 / 5 m; 30 s, 5 s, 10° |
| `app/test/acceptance/md1_theme_tokens_test.dart` | Açık/koyu tema: parlaklık, renk şeması ve `StatusColors` değerleri `tokens.md`'deki **sabit hex değerleriyle** (AppColors'a değil) karşılaştırılır; `onPrimary`/`primary` kontrastı ≥ 4.5:1; tipografi 56/36/22/16/14 sp ve ağırlıkları, tabular rakam; kart köşesi 16 dp |
| `app/test/acceptance/md1_app_test.dart` | Material yerelleştirmesi Türkçe (`okButtonLabel` = "Tamam"); uygulama başlığı Türkçe; açık/koyu modda gerçek arka plan rengi; `ThemeMode.system` platformun açık/koyu ayarını izliyor; ana buton 64 dp; `lib/` ve `test/` altında `package:flutter/material.dart` içe aktarması yok (ADR-006) |

## Kriter → kanıt
| # | Kabul kriteri | Test / kontrol | Sonuç | Kanıt |
|---|---|---|---|---|
| 1 | `app/` altında Android ve iOS hedefli Flutter projesi; `flutter analyze` ve `flutter test` temiz | `app/android`, `app/ios` mevcut (`edu.yildiz.cdtp.cdtp_app` / `edu.yildiz.cdtp.cdtpApp`); CI analyze + tüm testler (Developer + Tester) | Geçti | `b5e76c2` – check-run 137952201228 (pull_request) ve 137952159194 (push): `success`. Analyze bilgi düzeyi uyarılarda bile başarısız olduğundan yeni testler de lint açısından temiz |
| 2 | `spec_config.dart`: 1 Hz, 2 s kopma, ±2 s, 0,8–1,2 m, 30 s denge, 5 s şarj | `md1_spec_config_test.dart` (10 test) + Developer'ın `spec_config_test.dart`'ı | Geçti | Aynı check-run'lar |
| 3 | Türkçe arayüz, açık/koyu tema | `md1_app_test.dart`, `md1_theme_tokens_test.dart` + Developer'ın `widget_test.dart`, `theme_test.dart`'ı | Geçti | Aynı check-run'lar |
| 4 | GitHub Actions: her PR'da analyze + test | `.github/workflows/app.yml` `pull_request` tetiği; PR #2'de pull_request olayıyla koşan iş | Geçti | Run 45248689879 / check-run 137952201228 (`pull_request`, bootstrap atlandı) |

## Notlar
- Kriter 4: tetik `paths: app/**, .github/workflows/app.yml` ile sınırlı; uygulamaya dokunmayan PR'larda (ör. yalnız doküman) çalışmaz. Bu kabul edilebilir bir yorum, PO'nun bilgisine.
- Kriter 3 kapsamı dışında kalan gözlem: ana ekrandaki uygulama adı `cdtp_app` / `Cdtp App` (inceleme Öneri 6). Otomatik test edilmedi.
- Manuel test gerekmiyor; gerçek cihazda kurulum MD-15'te doğrulanacak.
- Bulunan hata: yok (`MD-BUG` açılmadı).
