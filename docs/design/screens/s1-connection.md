# S1 Bağlantı

**Amaç:** Robota Wi-Fi üzerinden bağlanmak ve bağlantının sağlıklı olduğunu doğrulamak. **Backlog:** MD-3

## Bileşenler
- Başlık: "Robota Bağlan"
- Bilgi kutusu: "Telefonu robotun Wi-Fi ağına (CDTP-ROBOT-…) bağlayın."
- Bağlantı adresi kartı: kayıtlı uç nokta (`ws://adres:port/yol`) ya da "Henüz girilmedi". Adres alanı S1'de yok; sağ üstte **Ayarlar** (dişli) ve adres yoksa "Bağlantı ayarlarını gir" butonu → **Bağlantı ayarları** ekranı (Adres, Port, Yol; varsayılan değer yok). MD-17, ADR-008.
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
