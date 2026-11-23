# S6 Sonuç Raporu

**Amaç:** Otomatik kararı, gerekçesini ve kaydın bütünlüğünü göstermek. **Backlog:** MD-10, MD-11, MD-12

## Bileşenler
1. **Karar bandı** (tam genişlik): büyük ✓ **GEÇTİ** (yeşil) ya da ✕ **KALDI** (kırmızı); altında görev adı ve tarih-saat.
2. **Kriter tablosu** üç bölüm: **Görev kriterleri**, **Ortak kurallar**, **Bilgi (kararı etkilemez)**. Her satır: `Kriter · kaynak [Ş/U/B] | Ölçülen | Eşik | ✓/✕`. İçerik `docs/task-criteria.md` ile birebir; Kaldı durumunda ihlal edilen satır kırmızı ve en üstte. G3/G4'te son durma konumunun istasyona uzaklığı ve varış anı ayrıca gösterilir; şarj anı telemetri yedeğinden geldiyse "yaklaşık" etiketi. G4'te istasyon bölgesindeki bekleme varsa bilgi satırı: "İstasyon yanında X s bekleme – A4 için sayılmadı".
3. **Olaylar zaman çizelgesi:** Başlat 00:00.0 · Hareket başladı 00:01.2 · Durdu 00:09.4 · Bitir 00:12.4 · bağlantı kopmaları.
4. **Video:** küçük oynatıcı (zaman damgası katmanıyla).
5. **Bütünlük:** "🔒 Kayıt mühürlü · SHA-256 3f9a…c21e · Doğrulandı ✓". Bozulmuşsa kırmızı "⚠ Bütünlük bozuk".
6. **Butonlar:** Paylaş (PDF / JSON / video) · Yeni test.

## Notlar
- Düzenleme butonu yok. Karar ve metrikler salt okunur.
