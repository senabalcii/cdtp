# cdtp_app

CDTP mobil değerlendirme uygulaması (Flutter, Android + iOS).

## Çalıştırma
```bash
cd app
flutter pub get
flutter run            # bağlı telefon veya emülatör
flutter test           # testler
flutter analyze        # statik analiz
```

`android/` ve `ios/` klasörleri ilk CI çalışmasında `flutter create` ile üretilip repoya eklenir. Yerelde eksikse:
```bash
flutter create --platforms=android,ios --org edu.yildiz.cdtp --project-name cdtp_app .
```

## Yapı
| Klasör | İçerik |
|---|---|
| `lib/core/` | `spec_config.dart` (şartname eşikleri), tema |
| `lib/data/` | robot bağlantısı, kayıt depolama (MD-3+) |
| `lib/domain/` | görev değerlendirme mantığı, saf Dart (MD-10) |
| `lib/features/<ekran>/` | ekranlar |

Şartname eşikleri yalnız `lib/core/spec_config.dart` içinde tutulur.
