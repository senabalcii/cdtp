# Telefonda deneme rehberi (Android)

## 1. Kurulum
1. GitHub'da depoyu aç → **Releases** → en yeni **"Deneme sürümü N"** → `cdtp-deneme.apk` dosyasını telefona indir.
   - Releases'ta yoksa: **Actions** → **apk** iş akışı → son başarılı çalıştırma → **Artifacts** altındaki `cdtp-apk` (zip). Zip'i açınca APK çıkar.
2. APK'ya dokun. Android "bilinmeyen kaynaklardan yükleme" izni isterse, tarayıcıya ya da Dosyalar uygulamasına bu izni ver.
3. Uygulama adı: **cdtp_app**. Bu bir debug sürümüdür; ilk açılış birkaç saniye sürebilir.

## 2. İşaretçiler
- `cdtp-isaretciler.pdf` dosyasını **%100 ölçekte** (sayfaya sığdırmadan) yazdır.
  - Sayfa 1: robot (ID 0, 10 cm) ve istasyon (ID 1, 10 cm).
  - Sayfa 2: ilaç kutusu (ID 2, 6 cm).
- Siyah karenin bir kenarını cetvelle ölç; kalibrasyonun 2. adımında bu değeri gir.
- Robot işaretçisi robotun **ön** yüzüne, düz ve kameraya dönük yapıştırılır.

## 3. Robot yoksa: sahte robot
Telefon ile aynı Wi-Fi ağındaki bir bilgisayarda:
```
cd tools/mock_robot
pip install -r requirements.txt
python mock_robot.py --host 0.0.0.0 --port 8765 --scenario normal
```
Uygulamada **Bağlantı ayarları** ekranında adres olarak bilgisayarın Wi-Fi IP'sini (ör. `192.168.1.23`) ve port olarak `8765` yaz, yolu boş bırak, sonra **Bağlan**'a bas.
Şarj olayını denemek için `--scenario charging` kullan (8. saniyede şarj başlar).

## 4. Deneme sırası
1. **Bağlan** → Ana Panel'de pil ve eğim değerleri canlı görünmeli (1 Hz).
2. Kamera izni iste(n)ir → **İzin ver**.
3. **Kalibre et**:
   1. Telefonu sabitle; robot işaretçisi kamerada görününce "İşaretçi bulundu ✓" yazar.
   2. Ölçtüğün işaretçi boyutunu gir.
   3. İstasyon işaretçisi görünürken robotu istasyona koy → **İstasyon noktasını kaydet**.
   4. **Başlangıcı işaretle**, ardından işaretçiyi 1 m it. "Ölçülen" değeri 0,95–1,05 m arasında yeşil görünmeli.
   5. **Kaydet**.
4. Görev seç → **Testi Başlat**.
   - Sayaç, Hareket/Yön rozetleri ve kamera önizlemesi çalışmalı.
   - İşaretçiyi 1 s'den fazla kapatırsan "İşaretçi görünmüyor" uyarısı çıkmalı.
5. **Testi Bitir** (1 s basılı tut) ya da otomatik bitiş ("Görev tamamlandı") → gerekirse kutu sorusu → **Sonuç raporu** (GEÇTİ/KALDI, gerekçeler, 🔒 mühür).
6. Sağ üstteki saat ikonu → **Geçmiş** → bir teste dokun → paylaş simgesiyle rapor (.txt), JSON ve video paylaşılır.

## 5. Not almak istediğimiz şeyler
- Kare akışı akıcı mı, önizleme takılıyor mu (kayıt + analiz aynı anda)?
- 1 m doğrulamasında ölçülen değer.
- G2'de 1 m sürdüğünde mesafe ve yönün doğru çıkıp çıkmadığı.
- 5–6 dakikalık bir testte kaydın kesilip kesilmediği ve telefonun ısınması.
- Bir sorun görürsen ekran görüntüsünü bana gönder.

## Bilinen sınırlar
- **iPhone:** sürüm yok; imzalı iOS derlemesi için Apple geliştirici hesabı ve Mac gerekiyor.
- **PDF rapor:** henüz yok. Rapor şimdilik metin (.txt) ve JSON olarak paylaşılıyor; Türkçe harfler için gömülü yazı tipi gerekiyor.
- **İnceleme:** bu sürüm, testleri CI'da geçmiş ama bağımsız incelemesi bitmemiş (MD-8 ile MD-14 arası) kodu içeriyor.
