# S2b Görev Kriterleri (uygulama içi)

**Amaç:** Seçili görevin geçme kriterlerini ve şartlarını testten önce uygulamada göstermek (Sena'nın isteği, 23.11.2026). **Backlog:** MD-5, MD-10

## Giriş
- S2'de "Geçme kriterleri ›" bağlantısı → seçili görevle açılır.

## Bileşenler
1. Başlık: görev adı, modül ve şartname maddesi (ör. "Modül B · Ö1-2, Ö1-3"), G2'de beklenen yön.
2. Görev sekmeleri: Denge · Yönlendirme · Şarj · Bütünleşik.
3. Amaç, başlangıç ve bitiş koşulu (1–2 satır).
4. **"Geçmek için hepsi sağlanmalı"** listesi: her kriter için ad, eşik (büyük), kaynak + açıklama, etiket **ŞARTNAME** / **UYGULAMA**. G4'te A1…A6 adımları sıralı.
5. **Ortak şartlar** kutusu: bağlantı kopması ≤ 2 s, düşme yok, kutu robotta (kullanıcı beyanı), kayıt mühürlü, süre ±2 s.
6. "Bilgi olarak raporlanır" satırı ([B] değerler).
7. **Bu görevle testi başlat** → S4.

## Kural
- İçerik `docs/task-criteria.md` ile ve uygulamada `spec_config.dart` değerleriyle birebir aynı; metin sabit yazılmaz, eşikler yapılandırmadan okunur.
