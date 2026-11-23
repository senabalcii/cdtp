# S1 Bağlantı

**Amaç:** Robota Wi-Fi üzerinden bağlanmak ve bağlantının sağlıklı olduğunu doğrulamak. **Backlog:** MD-3

## Bileşenler
- Başlık: "Robota Bağlan"
- Bilgi kutusu: "Telefonu robotun Wi-Fi ağına (CDTP-ROBOT-…) bağlayın."
- Adres alanı: varsayılan `192.168.4.1`, port `8765` (gelişmiş bölümde). Son kullanılan adres hatırlanır.
- Birincil buton: **Bağlan** (64 dp).
- Durum kartı (bağlantı denemesinden sonra görünür):
  - Durum: ● Bağlı / ◐ Zayıf / ✕ Koptu / ⟳ Bağlanıyor
  - Robot kimliği ve firmware sürümü (`hello` mesajından)
  - Veri sıklığı: "1,0 Hz", kayıp mesaj: "0"
- Bağlıyken birincil buton **Devam** olur → S2.

## Durumlar
| Durum | Görünüm |
|---|---|
| Boş | Adres alanı + Bağlan |
| Bağlanıyor | Buton içinde döner gösterge, "Bağlanıyor…" |
| Hata | Kırmızı kart: "Robota ulaşılamadı. Wi-Fi ağını ve adresi kontrol edin." + Tekrar dene |
| Bağlı | Yeşil kart, Devam butonu |
| Zayıf | Turuncu kart, "Veri gecikiyor" |
