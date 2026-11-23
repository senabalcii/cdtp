# S2b Görev Kriterleri (uygulama içi)

**Amaç:** Seçili görevin geçme kriterlerini ve şartlarını testten önce uygulamada göstermek (Sena'nın isteği, 23.11.2026). **Backlog:** MD-5, MD-10

## Giriş
- S2'de "Geçme kriterleri ›" bağlantısı → seçili görevle açılır.

## Bileşenler
1. Başlık: görev adı, modül ve şartname maddesi (ör. "Modül B · Ö1-2, Ö1-3"), G2'de beklenen yön.
2. Görev sekmeleri: Denge · Yönlendirme · Şarj · Bütünleşik.
3. Amaç, başlangıç ve bitiş koşulu (1–2 satır).
4. **"Geçmek için hepsi sağlanmalı"** listesi: yalnız [Ş] ve [U] kriterleri; her biri için ad, eşik (büyük), kaynak + açıklama, etiket **ŞARTNAME** / **UYGULAMA**. G4'te A4 → A5 sırası.
5. **Ortak şartlar** kutusu: robot düşmez, kutu robotta (kutu etiketiyle otomatik), kayıt mühürlenir. Ölçüm kesilirse kriter "ölçülemedi" olur.
6. **Zaman aşımı** satırı ayrı, göreve göre (`spec_config.dart`): G1 yok (32 s'de biter); G2: "60 s içinde bitmezse Kaldı"; G3: "60 s içinde şarj başlamazsa Kaldı"; G4: "300 s içinde şarj başlamazsa Kaldı". G4'te ayrıca "Hedef noktayı istasyondan en az 20 cm uzakta seçin" uyarısı.
7. "Bilgi olarak raporlanır, kararı etkilemez" satırı ([B] değerler, bağlantı kopmaları).
8. **Bu görevle testi başlat** → S4.

## Kural
- İçerik `docs/task-criteria.md` ile ve uygulamada `spec_config.dart` değerleriyle birebir aynı; metin sabit yazılmaz, eşikler yapılandırmadan okunur.
