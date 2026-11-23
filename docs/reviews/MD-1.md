# İnceleme – MD-1 Proje iskeleti ve şartname yapılandırması

- **PR:** #2 (`feature/MD-1-app-skeleton`)
- **İncelenen commit:** `6c06c50` (Developer'ın son commit'i)
- **İnceleyen:** Reviewer (Developer'dan ayrı alt ajan)
- **Karar:** **Düzeltme gerekli** – 1 zorunlu bulgu. Düzeltildikten sonra yeniden inceleme gerekmez; Tester kontrolü yeterli.

## Özet
İskelet temiz ve küçük. Eşikler tek dosyada (`app/lib/core/spec_config.dart`) ve şartname özetiyle (`docs/spec-summary.md`) birebir uyumlu; tema değerleri `docs/design/tokens.md` ile aynı; ADR-006'ya uyuluyor (hiçbir dosya `package:flutter/material.dart` içe aktarmıyor). Engelleyen tek konu, PR'a kapsam dışı derlenmiş Python dosyalarının girmiş olması.

## Zorunlu
1. **Kapsam dışı derleme çıktıları commit'lenmiş** – `tools/mock_robot/__pycache__/mock_robot.cpython-313.pyc`, `test_mock_robot.cpython-313.pyc`, `test_mock_robot.cpython-313-pytest-9.1.1.pyc` (commit `d24920c`). Bunlar MD-2'ye ait, makineye/Python sürümüne özgü ikili dosyalar; MD-1 PR'ında yeri yok. Kök dizinde `.gitignore` da yok, bu yüzden tekrar girecekler.
   **Düzeltme:** `git rm -r --cached tools/mock_robot/__pycache__` ve kökte `__pycache__/`, `*.pyc`, `.pytest_cache/` içeren bir `.gitignore`.

## Öneri (birleşmeyi engellemez)
1. **Workflow izinleri** – `.github/workflows/app.yml`: `analyze-and-test` işi için izin tanımlı değil, depo varsayılanını alıyor. Dosyanın en üstüne `permissions: contents: read` eklenip yazma izni yalnız `bootstrap-platforms` işinde bırakılmalı.
2. **Bootstrap işi artık gereksiz** – `app.yml:53-85`. `contents: write` ile otomatik commit atan iş güvenli kapsanmış: yalnız `push` + `refs/heads/feature/` için çalışıyor (fork PR'larında çalışmaz), yalnız klasörler eksikse commit atıyor ve `GITHUB_TOKEN` ile yapılan push yeni workflow tetiklemediği için **döngü riski yok**. Yine de `android/` ve `ios/` artık depoda; iş her feature push'unda boşa çalışıyor ve gereksiz bir yazma yetkisi taşıyor. MD-1 birleşince kaldırılmalı (veya `workflow_dispatch`'e çevrilmeli). Not: bot commit'i (`9a05ddf`) kendi başına CI'dan geçmedi; sonraki push'lar kapsadığı için sorun değil.
3. **Her push'ta CI iki kez çalışıyor** – `app.yml:3-8`: `push: feature/**` ve `pull_request` birlikte olduğundan aynı commit için iki "analyze + test" koşuyor (ör. `b5e76c2`: 137952159194 ve 137952201228). `push` tetiğini yalnız `main` ile sınırlamak yeter.
4. **Flutter sürümü sabit değil** – `app.yml:22-25` `channel: stable`. Şartname 4.1 final öncesi parametrelerin dondurulmasını istiyor; ADR-006'daki gibi bir kırılma (material → material_ui) yeniden yaşanmasın diye `flutter-version: 3.47.x` sabitlenmeli. Aynı nedenle `pubspec.yaml:7` `sdk: ^3.5.0` alt sınırı gerçek gereksinimi (Flutter 3.47+ / material_ui) yansıtmıyor; `environment.flutter` alt sınırı eklenmeli.
5. **Varsayılan gövde metni 14 sp** – `app/lib/core/theme/app_theme.dart:28-42`: yalnız `bodyLarge` 16 sp yapılmış; `Text` varsayılan olarak `bodyMedium` kullandığı için bağlantı ekranındaki açıklama metni (`connection_screen.dart:40`) M3 varsayılanı 14 sp ile çiziliyor. Token: "body 16 sp – Genel". `bodyMedium` da 16 sp yapılmalı.
6. **Uygulama adı İngilizce/teknik** – `android/app/src/main/AndroidManifest.xml:3` `cdtp_app`, `ios/Runner/Info.plist:10` `Cdtp App`. Ana ekranda Türkçe "CDTP Değerlendirme" görünmeli (MD-15'te de yapılabilir).
7. **İki kaynaklı tek bilgi** – `spec_config.dart:9-12`: `telemetryRateHz` ve `telemetryPeriod` aynı bilgiyi iki kez tutuyor. Birinin diğerinden türetilmesi (ya da tutarlılık testi – Tester ekledi) yeterli.
8. **Bütünleşik görevdeki 5 s denge** – spec 5.3 "5 s denge" ile başlıyor; `spec_config.dart`'ta karşılığı yok. MD-10'da eklenmeli; şimdi zorunlu değil.
9. **Workflow annotation adımı** – `app.yml:42-50` `grep -E "...|info|..."` geniş; ileride çok satır yakalarsa `head -40` ilk gerçek hatayı kesebilir. Şimdilik yeterli.

## Kontrol listesi
| # | Madde | Sonuç |
|---|---|---|
| 1 | Kapsam | Uygulama kısmı kapsamda; `__pycache__` kapsam dışı (Zorunlu 1) |
| 2 | Şartname sadakati | 1 Hz, 2 s, ±2 s, 0,8–1,2 m (iki uç dahil), 30 s, 5 s doğru; birimler `Duration` / metre ile açık. Zayıf bağlantı 1,5 s MD-3 ile uyumlu |
| 3 | Değiştirilemez kayıt | Bu maddede yok |
| 4 | Hata durumları | Bu maddede yok (bağlan butonu pasif) |
| 5 | Mimari | `core/` + `features/` ayrımı, UI'da iş mantığı yok |
| 6 | Testler | Eşik, sınır değer, kontrast ve widget testleri anlamlı |
| 7 | Okunabilirlik | İyi; doküman yorumları şartname maddelerine atıf yapıyor |
| 8 | Güvenlik | Gömülü IP/şifre yok; yalnız debug/profile'da `INTERNET` izni (Flutter varsayılanı). Release manifest'ine `INTERNET` MD-3'te eklenmeli. Workflow: bkz. Öneri 1–2 |

## Platform klasörleri (hafif bakış)
`applicationId`/`namespace` `edu.yildiz.cdtp.cdtp_app`, iOS bundle id `edu.yildiz.cdtp.cdtpApp`; standart `flutter create` çıktısı, şüpheli bir şey yok.

## Developer yanıtı (düzeltmeler)
- **Zorunlu bulgu giderildi:** `tools/mock_robot/__pycache__/*.pyc` repodan çıkarıldı; kökteki `.gitignore` (MD-2 ile `main`'e geldi) bunları dışarıda tutuyor. Branch `main` üzerine rebase edildi.
- **Ö1:** `app.yml`'ye üst düzeyde `permissions: contents: read` eklendi.
- **Ö2:** Platform klasörleri oluştuğu için `bootstrap-platforms` işi (yazma yetkili) kaldırıldı.
- **Ö3:** `push` tetikleyicisi yalnız `main`; PR'larda CI bir kez çalışır.
- **Ö5:** `bodyMedium` 16 sp yapıldı (varsayılan `Text` artık token'a uygun).
- **Ö4 (Flutter sürümünü sabitleme):** Final öncesi dondurma maddesi olarak backlog'a not edildi (MD-15 ile birlikte); şimdilik `stable` takip ediliyor.
- **Ö6, Ö8:** Uygulama adı MD-15'te, bütünleşik görev 5 s sabiti MD-10'da ele alınacak.

## Yeniden doğrulama (23.11.2026, bağımsız Reviewer/Tester, `main` @ `12eed32`)

| İddia | Kanıt | Sonuç |
|---|---|---|
| Zorunlu: `__pycache__` repodan çıktı | `git ls-tree -r origin/main` içinde `.pyc`/`__pycache__`/`.pytest_cache` = 0 dosya. `.pyc` yalnız feature branch commit'lerinde (`d24920c`) vardı; squash birleşme `9297f42` bunları içermiyor. Kök `.gitignore`: `__pycache__/`, `.pytest_cache/`, `*.pyc`. | ✓ |
| Ö1 workflow izinleri | `.github/workflows/app.yml:10-11` üst düzey `permissions: contents: read`. | ✓ |
| Ö2 bootstrap işi kaldırıldı | `app.yml`'de tek iş (`analyze-and-test`), `contents: write` yok, `bootstrap` geçmiyor. | ✓ (not aşağıda) |
| Ö3 push yalnız `main` | `on.push.branches: [main]`, `pull_request` ayrı; `paths` filtresi ikisinde de var. | ✓ |
| Ö5 `bodyMedium` 16 sp | `app/lib/core/theme/app_theme.dart:41` `bodyMedium: TextStyle(fontSize: 16, …)`. | ✓ (testi yok, aşağıda) |
| Ö4, Ö6, Ö8 ertelendi | MD-15 kabul kriterlerinde Flutter sürüm sabitleme ve uygulama adı var; Ö8 (5 s sabiti) MD-10'a bırakıldı — `docs/reviews/task-criteria-and-design.md` Ö12'de listelendi. | ✓ |

**CI:** `app/`'ye dokunan son `main` commit'i `9297f42` (MD-1 squash). Check-run `analyze + test` (id 137958833566): **completed / success**. Tek annotation: uyarı düzeyinde "Node.js 20 is deprecated … actions/checkout@v4" (GitHub'ın kendi uyarısı, kod hatası değil). Sonraki `main` commit'leri yalnız `docs/` değiştirdiği için `app` iş akışı tetiklenmedi (beklenen).

**Yeni küçük notlar (engellemez):**
- `app.yml` hâlâ "Generate platform folders if missing" adımını içeriyor (yazma yetkisi yok, push yok → güvenli). Ancak `android/`/`ios/` yanlışlıkla silinirse CI sessizce yeniden üretip yeşil kalır; artık klasörler depoda olduğu için adımın kaldırılması, eksikliğin CI'da görünmesini sağlar.
- `actions/checkout@v4` → `@v5` (Node 24) güncellemesi uyarıyı kaldırır.
- `bodyMedium` 16 sp için test yok (`app/test/acceptance/md1_theme_tokens_test.dart:120` yalnız `bodyLarge`'ı kontrol ediyor). Bir satırlık `expect(text.bodyMedium!.fontSize, 16)` eklenmesi gerilemeyi önler (MD-3/MD-4 PR'ında yapılabilir).

**Sonuç:** Developer yanıtındaki tüm iddialar doğrulandı; `main` yeşil. MD-1 `Bitti` durumu geçerli.
