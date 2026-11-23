# Durum

_Son güncelleme: 23.11.2026, 22:40_

## Biten
- Roller, iş akışı, şartname özeti, ADR-001…006, protokol taslağı v0.1.
- Backlog MD-1…MD-15 onaylandı.
- **MD-1 Bitti:** Flutter iskeleti (`app/`), `spec_config.dart`, açık/koyu tema, Türkçe, CI (PR #2). Reviewer bulgusu (pycache) giderildi.
- **MD-2 Bitti:** Sahte robot sunucusu, 5 senaryo, 17 test (PR #1). Reviewer bulguları Ö1, Ö2, Ö4, Ö5 giderildi.
- Görev bazlı ölçülebilir kriterler **v2.4** (`docs/task-criteria.md`): iki bağımsız incelemenin bulguları (Z1–Z9, Y1–Y8, N1–N3, R1–R5, K1–K3, V1–V3; beş inceleme turu) ve Sena'nın 4 kararı işlendi (kutu otomatik, yön açısı telemetriden, şarj olayı anında, sıkı eşikler yalnız bilgi). Protokol v0.2. Yeni madde MD-16.
- **Tasarım onaylandı** (Rev 3): S4 dikey, canlı kriterler (S4), uygulama içi kriter ekranı (S2b), gruplu rapor (S6), istasyon işaretçisi (S3), kriter panosu.

## Sırada
1. Kriterler v2 için bağımsız yeniden kontrol; tasarımın v2'ye uyarlanması.
2. Developer: MD-16 (sahte robot v0.2), MD-3 Robota bağlanma, MD-4 canlı şarj/eğim paneli.

## Açık sorular / ekiplerle konuşulacaklar
- Diğer ekiplere iletilecekler ve cevap beklenen sorular: **`docs/ekip-talepleri.md`**.

## Notlar
- Bulut çalışma alanı Flutter SDK indiremiyor; analyze/test GitHub Actions'ta çalışıyor, hatalar check annotation'ı olarak okunuyor.
- Flutter 3.47+ `material_ui` paketine geçiş (ADR-006).

## Bloklayıcılar
- Yok.
