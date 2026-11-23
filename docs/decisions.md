# Teknik Kararlar (ADR)

Her karar: bağlam, karar, sonuç. Yeni karar en alta eklenir.

## ADR-001 Uygulama çatısı: Flutter
- **Bağlam:** Uygulama hem Android hem iOS'ta çalışmalı (Sena'nın kararı, 23.11.2026). Kamera, video kaydı ve kare bazlı görüntü işleme gerekiyor.
- **Karar:** Flutter (stable kanal), Dart.
- **Sonuç:** Tek kod tabanı; `camera` paketiyle kare akışı; görüntü işleme için OpenCV bağlaması (`opencv_dart`) kullanılabilir. iOS derlemesi için Mac veya bulut derleme (Codemagic / EAS benzeri) gerekecek.

## ADR-002 Robot bağlantısı: Wi-Fi + WebSocket + JSON
- **Bağlam:** Haberleşme Wi-Fi olacak (Sena'nın kararı). 1 Hz telemetri, 2 s'den uzun kopmama şartı var.
- **Karar:** Robot tarafı (ör. ESP32 / Raspberry Pi) bir WebSocket sunucusu açar; uygulama istemcidir. Mesajlar JSON. Ayrıntı: `docs/protocol.md`.
- **Sonuç:** Robot ve telefon aynı ağda olmalı. Test alanında ağ belirsizliğine karşı robotun kendi erişim noktasını (SoftAP) açması önerilir. Protokol elektronik ekibiyle **anlaşılması gereken** bir sözleşmedir; değişiklikler Sena'ya sorulur.

## ADR-003 Kamera takibi: ArUco işaretçisi
- **Bağlam:** Kameradan konum, mesafe (0,8–1,2 m), yön ve dönüş tespiti gerekiyor. İşaretsiz takip ışık ve arka plana çok duyarlı.
- **Karar:** Robot gövdesinin kameraya bakan yüzüne bilinen boyutta bir ArUco işaretçisi yapıştırılır. Mesafe, işaretçinin bilinen kenar uzunluğundan ölçeklenir; yön ve dönüş, işaretçinin poz/açısından çıkarılır.
- **Sonuç:** Kontrol/mekanik ekibinden işaretçi için yer istenmeli (Sena'ya sorulacak). Yedek yöntem: zemine konan referans işaretçisiyle düzlem kalibrasyonu.

## ADR-004 Değiştirilemez sonuç kaydı
- **Bağlam:** Ö4-4: sonuç sonradan elle "geçti" yapılamamalı.
- **Karar:** Her test kaydı (ölçümler + karar + video dosya özeti) tek bir JSON olarak yazılır; video dosyasının ve JSON'un SHA-256 özeti alınır, kayıtlar önceki kaydın özetini de içeren bir zincir (hash chain) oluşturur. Uygulamada sonucu düzenleyen bir arayüz bulunmaz.
- **Sonuç:** Rapor ekranı özet doğrulamasını gösterir ("Kayıt bütünlüğü: doğrulandı"). Rapor PDF/JSON olarak dışa aktarılabilir.

## ADR-005 Sahte robot ile geliştirme
- **Bağlam:** Robot donanımı dönem ortasına kadar hazır olmayacak.
- **Karar:** `tools/mock_robot/` altında protokolü birebir uygulayan bir sahte WebSocket sunucusu (Python). Senaryolar: normal, kopma, bozuk veri, şarj başlangıcı, yüksek eğim.
- **Sonuç:** Tüm bağlantı testleri ve demo bu sunucu ile robot olmadan yapılabilir; elektronik ekibine de referans uygulama olur.

## ADR-006 Material kütüphanesi: `material_ui` paketi
- **Bağlam:** Flutter 3.47'den itibaren `package:flutter/material.dart` kullanımdan kaldırıldı (deprecated); Material bileşenleri ayrı `material_ui` paketine taşındı. `flutter analyze` bu uyarılarla başarısız oluyor.
- **Karar:** Tüm içe aktarmalar `package:material_ui/material_ui.dart`; yerelleştirme `GlobalMaterialLocalizations.delegates` (material_ui) ile. `flutter_localizations` doğrudan kullanılmıyor.
- **Sonuç:** Yeni kod `package:flutter/material.dart` içe aktarmaz. Eski içe aktarma kullanan bir üçüncü parti paket gerekirse `MaterialUiCompatibilityBridge` değerlendirilir.
