# S1b Bağlantı ayarları

**Amaç:** Robotun bağlantı adresini, portunu ve yolunu girmek. Uygulamada varsayılan değer yoktur; değerler robot ekibinden alınır (Sena kararı 30.11.2026, ADR-008). **Backlog:** MD-17

## Giriş
- S1 sağ üstteki dişli (yalnız bağlı değilken etkin) ya da adres yoksa "Bağlantı ayarlarını gir" butonu.

## Bileşenler
- Başlık "Bağlantı ayarları", geri butonu (48 dp).
- Açıklama: "Robotun bağlantı bilgilerini robot ekibinden alın. Uygulamada varsayılan değer yoktur."
- **Adres (IP ya da ad)** – metin, boşluksuz.
- **Port** – sayı klavyesi, 1–65535.
- **Yol (isteğe bağlı)** – boşsa kök `/`.
- **Kaydet** (64 dp). Geçerliyse kaydedip S1'e döner; S1'de `ws://adres:port/yol` görünür.

## Durumlar
- Hatalı alan: kırmızı kenarlık + simge + Türkçe metin ("Adres gerekli.", "Port 1–65535 arasında bir sayı olmalı.", "Yol boşluk içeremez."). Kaydedilmez, ekran açık kalır.
- Kayıtlı değer varsa alanlar onunla dolu açılır (`wss://` adres korunur).

## S1 değişikliği
- S1'de adres alanı yok; "Robot bağlantı adresi" kartı kayıtlı uç noktayı ya da "Henüz girilmedi"yi gösterir. Adres yoksa "Bağlan" pasif.
