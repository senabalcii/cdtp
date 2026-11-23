# Durum

_Son güncelleme: 23.11.2026, 22:40_

## Biten
- Roller, iş akışı, şartname özeti, ADR-001…006, protokol taslağı v0.1.
- Backlog MD-1…MD-15 onaylandı.
- **MD-1 Bitti:** Flutter iskeleti (`app/`), `spec_config.dart`, açık/koyu tema, Türkçe, CI (PR #2). Reviewer bulgusu (pycache) giderildi.
- **MD-2 Bitti:** Sahte robot sunucusu, 5 senaryo, 17 test (PR #1). Reviewer bulguları Ö1, Ö2, Ö4, Ö5 giderildi.
- Görev bazlı ölçülebilir kriterler: `docs/task-criteria.md` ([U] eşikleri Sena onayladı, denemede ayarlanacak).
- Tasarım Rev 3: S4 dikey, canlı kriterler (S4), uygulama içi kriter ekranı (S2b), gruplu rapor (S6), istasyon işaretçisi (S3), kriter panosu.

## Sırada
1. Sena'nın Rev 3 tasarım onayı → ekranlı maddeler `Tasarlandı`.
2. Developer: MD-3 Robota bağlanma (mock ile).

## Açık sorular / ekiplerle konuşulacaklar
- **Mekanik:** robot üzerinde 10 cm ArUco işaretçisi + **şarj istasyonunda ikinci işaretçi**.
- **Elektronik:** `docs/protocol.md` taslağı; `charging` bilgisi CHG/STAT'tan.

## Notlar
- Bulut çalışma alanı Flutter SDK indiremiyor; analyze/test GitHub Actions'ta çalışıyor, hatalar check annotation'ı olarak okunuyor.
- Flutter 3.47+ `material_ui` paketine geçiş (ADR-006).

## Bloklayıcılar
- Yok.
