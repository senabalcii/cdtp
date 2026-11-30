# Durum

_Son güncelleme: 23.11.2026, 22:40_

## Biten
- Roller, iş akışı, şartname özeti, ADR-001…006, protokol taslağı v0.1.
- Backlog MD-1…MD-15 onaylandı.
- **MD-1 Bitti:** Flutter iskeleti (`app/`), `spec_config.dart`, açık/koyu tema, Türkçe, CI (PR #2). Reviewer bulgusu (pycache) giderildi.
- **MD-5 Bitti:** S2 görev kartları + kalibrasyon satırı + Başlat (neden yazılı), G2 yön seçimi (varsayılan yok, her testte sıfırlanır), S2b Görev Kriterleri (sayılar SpecConfig'ten), S4 canlı test (0,1 s sayaç, Pil·Eğim·Bağlantı, kopma şeridi, 1 s basılı tut Bitir, geri kapalı, ekran açık). PR #7, 358 test. İnceleme Z1 (wakelock) giderildi. Ertelenenler: Ö1 monoton saat + Ö2 kayıt hatası durumu (MD-6'da zorunlu), Ö5 kurulum durumu uygulama düzeyine (MD-7), Ö9 değerlendirme eşikleri (MD-8/10), Ö11 otomatik bitiş/zaman aşımı (MD-13/10), Ö14–Ö15 küçük. Telefonda manuel plan: `docs/test-plans/MD-5-manual.md`.
- **MD-4 Bitti:** Ana Panel'de canlı pil %, "Şarj oluyor", eğim (1 ondalık) + yarım daire gösterge, 10° üzeri uyarı, 2 s'den eski veride gri + "Bağlantı yok" (PR #6). 236 test. İnceleme Z1 (2× yazıda rozet taşması) ve 6 öneri giderildi. **Ö4-1 tamamlandı.** Telefonda okunurluk planı: `docs/test-plans/MD-4-manual.md`.
- **MD-17 Bitti:** Bağlantı ayarları ekranı (adres, port, yol; varsayılan yok), mesaj biçimi tek adaptörde (PR #5). 187 test. İnceleme Z1 (kapsam boşluğu) Tester testleriyle kapandı; Ö1, Ö2, Ö6, Ö7 giderildi. Tasarım Rev 9 (S1, S1 ilk açılış, S1b) Sena tarafından onaylandı (30.11.2026).
- **MD-3 Bitti:** Robota bağlanma: adres hatırlama, Bağlı/Zayıf/Koptu (1,5 s / 2 s), otomatik yeniden bağlanma, Hz ve kayıp mesaj, saat eşleme, yalnız ping gönderimi (PR #4). 154 test; CI'da gerçek sahte robotla 3 entegrasyon testi (Koptu son veriden 2037 ms sonra, sunucu dönünce 441 ms'de Bağlı). İnceleme Z1, Z2 ve 7 öneri giderildi. Telefonda manuel test planı: `docs/test-plans/MD-3-manual.md`.
- **MD-16 Bitti:** Sahte robota yön açısı, anında şarj olayı, saat eşlemesi, 43 test (PR #3). Reviewer önerileri Ö1, Ö3, Ö4 giderildi.
- **MD-2 Bitti:** Sahte robot sunucusu, 5 senaryo, 17 test (PR #1). Reviewer bulguları Ö1, Ö2, Ö4, Ö5 giderildi.
- Görev bazlı ölçülebilir kriterler **v2.4** (`docs/task-criteria.md`): iki bağımsız incelemenin bulguları (Z1–Z9, Y1–Y8, N1–N3, R1–R5, K1–K3, V1–V3; beş inceleme turu) ve Sena'nın 4 kararı işlendi (kutu otomatik, yön açısı telemetriden, şarj olayı anında, sıkı eşikler yalnız bilgi). yer tutucu mesaj biçimi. Yeni madde MD-16.
- **Tasarım onaylandı** (Rev 3): S4 dikey, canlı kriterler (S4), uygulama içi kriter ekranı (S2b), gruplu rapor (S6), istasyon işaretçisi (S3), kriter panosu.

- **Karar (Sena, 30.11.2026):** Robot tarafı tanımlanmaz; bağlantı uç noktası Ayarlar'dan, mesaj biçimi tek adaptörde (ADR-008). `docs/protocol.md` ve elektronik/kontrol ekibi talepleri kaldırıldı. MD-17 açıldı.

## Sırada
1. Sena: MD-3'ü telefonda dene (`docs/test-plans/MD-3-manual.md`).
2. Developer: MD-6 kamera kaydı ve kare akışı (önce kayıt + kare akışının birlikte çalıştığını doğrulama).

## Açık sorular / ekiplerle konuşulacaklar
- Diğer ekiplere iletilecekler ve cevap beklenen sorular: **`docs/ekip-talepleri.md`**.

## Notlar
- Bulut çalışma alanı Flutter SDK indiremiyor; analyze/test GitHub Actions'ta çalışıyor, hatalar check annotation'ı olarak okunuyor.
- Flutter 3.47+ `material_ui` paketine geçiş (ADR-006).

## Bloklayıcılar
- Yok.
