# S6 Sonuç Raporu

**Amaç:** Otomatik kararı, gerekçesini ve kaydın bütünlüğünü göstermek. **Backlog:** MD-10, MD-11, MD-12

## Bileşenler
1. **Karar bandı** (tam genişlik): büyük ✓ **GEÇTİ** (yeşil) ya da ✕ **KALDI** (kırmızı); altında görev adı ve tarih-saat.
2. **Metrik tablosu:** her satır `Metrik | Ölçülen | Eşik | ✓/✕`
   - ör. Mesafe `1,04 m` | `0,8–1,2 m` | ✓
   - Yön `İleri` | `İleri` | ✓
   - Süre `12,4 s` | — | bilgi
   - Yük `Kutu robotta (kullanıcı beyanı)` | `Robotta` | ✓
3. **Olaylar zaman çizelgesi:** Başlat 00:00.0 · Hareket başladı 00:01.2 · Durdu 00:09.8 · Bitir 00:12.4 · bağlantı kopmaları.
4. **Video:** küçük oynatıcı (zaman damgası katmanıyla).
5. **Bütünlük:** "🔒 Kayıt mühürlü · SHA-256 3f9a…c21e · Doğrulandı ✓". Bozulmuşsa kırmızı "⚠ Bütünlük bozuk".
6. **Butonlar:** Paylaş (PDF / JSON / video) · Yeni test.

## Notlar
- Düzenleme butonu yok. Karar ve metrikler salt okunur.
