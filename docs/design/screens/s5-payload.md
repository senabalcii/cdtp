# S5 Kutu Durumu (yalnız belirsizlikte)

**Amaç:** Kutu durumu normalde kutu işaretçisiyle (ID 2) **otomatik** belirlenir (Sena kararı, 23.11.2026, kriterler v2). Bu ekran yalnız kutu işaretçisi test sırasında 2 s'den uzun görünmediyse açılır ve kullanıcı onayını **kullanıcı beyanı** olarak alır. **Backlog:** MD-10

## Bileşenler
- Başlık: "Kutu etiketi görünmedi. İlaç kutusu robotun üzerinde mi?"
- Alt metin: "Bu seçim raporda **kullanıcı beyanı** olarak yer alır ve sonradan değiştirilemez."
- İki büyük kart buton (her biri 120 dp):
  - ✓ **Kutu robotta** (yeşil kenarlık)
  - ✕ **Kutu düştü** (kırmızı kenarlık)
- Seçimden sonra onay: "**Kutu robotta** olarak kaydedilecek. Onaylıyor musunuz?" [Geri] [Onayla]
- Onay → rapor üretilir ve mühürlenir → S6.

## Notlar
- Geri tuşu yok; seçim zorunlu.
- Kutu işaretçisi göründüyse bu ekran atlanır, S4'ten doğrudan S6'ya geçilir.
