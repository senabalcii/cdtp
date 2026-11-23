# S5 Yük Durumu

**Amaç:** Taşınan ilaç kutusunun durumunu kullanıcı beyanı olarak almak (Sena'nın kararı, 23.11.2026). **Backlog:** MD-10

## Bileşenler
- Başlık: "İlaç kutusu robotun üzerinde mi?"
- Alt metin: "Bu seçim raporda **kullanıcı beyanı** olarak yer alır ve sonradan değiştirilemez."
- İki büyük kart buton (her biri 120 dp):
  - ✓ **Kutu robotta** (yeşil kenarlık)
  - ✕ **Kutu düştü** (kırmızı kenarlık)
- Seçimden sonra onay: "**Kutu robotta** olarak kaydedilecek. Onaylıyor musunuz?" [Geri] [Onayla]
- Onay → rapor üretilir ve mühürlenir → S6.

## Notlar
- Geri tuşu yok; seçim zorunlu.
- Tüm görevlerde sorulur (robot her testte kutuyu taşır, şartname 7).
