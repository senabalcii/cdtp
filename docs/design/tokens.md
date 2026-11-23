# Tasarım Değişkenleri

Developer bunları `app/lib/core/theme/` altında `ThemeData`'ya çevirir.

## Renkler
| Ad | Açık tema | Koyu tema | Kullanım |
|---|---|---|---|
| primary | `#0B5CAD` | `#7FB6F0` | Ana butonlar, seçili öğe |
| surface | `#FFFFFF` | `#121417` | Arka plan |
| surfaceAlt | `#F2F4F7` | `#1C1F24` | Kartlar |
| onSurface | `#14171A` | `#E8EAED` | Metin |
| muted | `#5B6470` | `#9AA3AE` | İkincil metin, bayat veri |
| success | `#1E7B3A` | `#5CCB7E` | Bağlı, Geçti, şarj oluyor |
| warning | `#A15C00` | `#F0B35A` | Zayıf bağlantı, eğim > 10° |
| danger | `#B3261E` | `#F2867E` | Koptu, Kaldı, düştü, kayıt |

Durumlar hiçbir zaman yalnız renkle verilmez: her zaman ikon + metin.

## Tipografi (Roboto / SF varsayılan)
| Ad | Boyut | Ağırlık | Kullanım |
|---|---|---|---|
| display | 56 sp | 700, tabular rakam | Test sayacı |
| metric | 36 sp | 600, tabular rakam | Pil %, eğim |
| title | 22 sp | 600 | Ekran başlığı |
| body | 16 sp | 400 | Genel |
| label | 14 sp | 500 | Etiketler |

## Ölçüler
- Boşluk birimi 8 dp (8/16/24/32).
- Köşe yarıçapı: kart 16 dp, buton 12 dp.
- Dokunma alanı ≥ 48 dp; ana eylem butonları 64 dp yükseklik.
- Kontrast ≥ 4.5:1.
