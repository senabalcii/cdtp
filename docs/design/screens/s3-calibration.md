# S3 Kalibrasyon

**Amaç:** Telefon sabitlendikten sonra işaretçiyi bulmak ve mesafe ölçeğini doğrulamak. **Backlog:** MD-7

## Adımlar (üstte 1-2-3-4 ilerleme göstergesi)
1. **Telefonu yerleştir:** Tam ekran kamera önizlemesi. İpucu: "Telefonu sabitleyin; robotun tüm hareket alanı görünsün." İşaretçi bulununca çevresinde yeşil çerçeve, "İşaretçi bulundu ✓". Bulunamazsa: "Robot üzerindeki işaretçiyi göremiyorum".
2. **İşaretçi boyutu:** Sayısal alan, varsayılan `10,0 cm`. "Etiketin bir kenarını cetvelle ölçün." (İşaretçi robotun **ön** yüzünde kabul edilir; Sena kararı 02.12.2026, yüz seçimi yok.)
3. **İstasyon:** (a) İstasyon işaretçisi (ID 1) bulunur. (b) "Robotu istasyona yerleştirin" denir; robot istasyondayken robot işaretçisinin konumu **İstasyon noktası** olarak kaydedilir (T6). G3 ve G4 için zorunlu; G1 ve G2 için atlanabilir.
4. **Doğrula (isteğe bağlı ama önerilir):** "Robotu 1 m ileri itin ya da sürün." → Ölçülen: `0,98 m` (yeşil: 0,95–1,05; değilse turuncu + "Tekrar dene").
- **Kaydet** → S2'ye döner, kalibrasyon zamanı kaydedilir.

## Durumlar
- Kamera izni yok: açıklama + "Ayarları aç" butonu.
- Telefon hareket ederse (ivmeölçer) uyarı: "Telefon hareket etti, kalibrasyonu yenileyin".
