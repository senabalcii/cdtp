# Robot simülatörü (bilgisayar ekranı)

Gerçek robot yokken uygulamanın görüntü işlemesini ve Bluetooth akışını birlikte denemek için kullanılır. Bilgisayar ekranında robot, şarj istasyonu ve ilaç kutusu gerçek ArUco işaretçileriyle çizilir. Robot küp şeklindedir ve dört yüzünde işaretçi vardır: ön 0, sağ 3, arka 4, sol 5. İstasyonun işaretçisi 1, kutununki 2'dir. Sen ekranı telefonla çekersin.

- **Ekran pencere gibi çizilir.** Telefon ekrandan ayarladığın mesafedeyse uygulama robotu 2–3 m uzakta görür ve gerçek metreyle ölçer. 1 m ileri giden robot uygulamada da yaklaşık 1 m ölçülür; sentetik kontrolde 0,985 m çıktı.
- **Sürüş eldiven komutu gibi işler.** Simülatörde verdiğin komut (İleri, Sol…), eğim ve şarj sahte Bluetooth robotuyla telefona gider. Kamera ve Bluetooth aynı olayı anlatır.

## Çalıştırma (Mac)

```bash
cd cdtp            # projenin klasörü
git pull
pip3 install -r tools/mock_robot/requirements.txt
python3 tools/mock_robot/mock_robot.py --sim
```

1. Tarayıcıda **http://localhost:8000** adresini aç. Sağ panelde "Bluetooth robot: bağlı" yazmalı. Tarayıcıyı tam ekran yap.
2. **Ayar** bölümündeki ölçeği ayarla: çubuk cetvelle tam **10 cm** olana kadar kaydırıcıyı oynat. Bunu bir kez yapman yeterli, tarayıcı ayarı hatırlar.
3. Telefonu ekranın önüne koy:
   - Kamera kırmızı artıya baksın ve ekrana dik dursun.
   - Telefonun kamerasıyla ekran arasını ölçüp **Telefon–ekran mesafesi** kutusuna yaz. Varsayılan 40 cm.
   - Tripod ya da kitap yığını kullan; telefon test boyunca kıpırdamamalı.
4. Uygulamada **Bağlantı ayarları → Robotu tara → CDTP-Mock → Kaydet → Bağlan**.
5. **Kalibrasyon** yap. Robot başlangıçta istasyonda durur, istasyon adımı bu yüzden doğrudan çalışır.
6. Görev seç ve **Testi Başlat**'a bas. Sonra simülatörde görevin senaryo düğmesine bas (G1–G4). Senaryo robotu başlangıç yerine koyar ve 3 saniye sonra hareket ettirir.

## Neler denenebilir

| Simülatörde | Uygulamada beklenen |
|---|---|
| G1 Statik denge (32 s bekle) | Geçti |
| G1 + "Robotu düşür" | Kaldı (düştü) |
| G2 1 m ileri / geri | Geçti, ~1,00 m |
| G2 ileri seçip "1 m geri" oynat | Kaldı (yanlış yön) |
| G3 Şarj | Geçti (şarj 1 s'de başlar) |
| G3 + "Şarj geç başlasın" | Kaldı (Δ > 5 s) |
| G4 Bütünleşik | Geçti |
| G4 + beklerken "Kutuyu düşür" | Kaldı (kutu düştü) |
| "Eldiven bağlantısı kopsun" | Canlı panelde "Eldiven–robot: Bağlantı yok" |
| Ok tuşları | Canlı panelde "Sağa dön komutu alındı" vb.; Hareket/Yön etiketleri |

## Sınırlar
- **Mesafe ve açı:** Telefon ayarlanan mesafede ve ekrana dik değilse ölçülen mesafe orantılı olarak kayar. Örneğin 40 cm yerine 44 cm'de duruyorsan ileri-geri hareket yaklaşık %10 fazla ölçülür.
- **Işık:** Ekran parlaklığını yüksek tut, yansımadan kaçın.
- **Kamera dışı değerler:** Pil, simülatörde değil sahte robotun kendi senaryosundan gelir.
- **Sayfayı tek başına açmak:** Sayfayı Python'suz (dosyaya çift tıklayarak) açarsan yalnız görüntü çalışır, telefona Bluetooth verisi gitmez.
