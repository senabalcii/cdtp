# CDTP Mobil Uygulama: Teslim Rehberi

YTÜ EEF ÇDTP 2026-2027 Güz projesi "İki Tekerlekli Ev İçi Hasta Destek Robotu"nun **Modül D: Mobil izleme ve değerlendirme** uygulaması.

Uygulamanın işi:
- Robotu telefon kamerasıyla izler: işaretçiler, konum, mesafe, yön, düşme, kutu.
- Robotun ESP32'sinden **Bluetooth LE** ile şarj, eğim, pil ve eldiven komutunu okur.
- Görevleri (G1–G4) otomatik değerlendirir; mühürlü test kaydı ve rapor üretir.

Uygulama robota **hiçbir komut göndermez**; robot eldivenle sürülür (şartname 5.1).

Bu belge üç bölümden oluşur:
- **A. Kurulum:** bilgisayar ve telefona göre dört başlık.
- **B. ESP32'ye bağlanma.**
- **C. Uygulamanın kurulumu ve kullanımı:** işaretçiler, kalibrasyon, test.

Sonda devralan kişi için geliştirici notları var.

Depo: **https://github.com/senabalcii/cdtp** (herkese açık).

---

# A. Kurulum

Elindeki bilgisayar ve telefona uyan başlığı izle. Her başlık kendi içinde eksiksizdir.

## A1. Bilgisayar: Mac · Telefon: Android

**1. Uygulamayı telefona kur**
1. Telefondan şu linki aç; en güncel sürüm iner:
   **https://github.com/senabalcii/cdtp/releases/latest/download/cdtp.apk**
2. **cdtp.apk**'ya dokun.
   - "Bilinmeyen uygulamaları yükle" uyarısı çıkarsa **Ayarlar**'a gir, tarayıcın için izni aç ve geri gelip **Yükle**'ye bas.
3. Uygulamayı aç ve izinleri ver:
   - **Kamera**
   - **Yakındaki cihazlar (Bluetooth)**
   - Android 11 ve altında **Konum** iznini de ver. Bu sürümlerde tarama sırasında telefonun Konum'u açık olmalı.
4. Android 7.0 ve üstü gerekir. Güncellemek için aynı linkten indirip kurman yeterli; kayıtlar silinmez.

**2. Mac'i hazırla (bir kez)**
1. **Homebrew**'u kur: brew.sh sitesindeki tek satırlık komutu Terminal'e yapıştır. Bitince ekranda çıkan **"Next steps"** komutlarını da çalıştır.
2. Terminal'de:
   ```
   brew install git python
   cd ~/Desktop
   git clone https://github.com/senabalcii/cdtp.git
   cd cdtp
   python3 -m venv .venv
   source .venv/bin/activate
   pip install -r tools/mock_robot/requirements.txt
   ```

**3. Robotsuz deneme ortamını aç** (ayrıntı: C7)
```
cd ~/Desktop/cdtp
git pull
source .venv/bin/activate
python3 tools/mock_robot/mock_robot.py --sim
```
- macOS Terminal için Bluetooth izni isterse **İzin Ver** de. Pencere çıkmazsa izni **Sistem Ayarları → Gizlilik ve Güvenlik → Bluetooth** bölümünden Terminal'e ver.
- Tarayıcıda **http://localhost:8000** adresini aç.

## A2. Bilgisayar: Mac · Telefon: iPhone

Apple, App Store dışından indirilen uygulamaya izin vermez. Uygulama Mac'ten **Xcode ve kabloyla** kurulur. Ücretsiz Apple kimliğiyle kurulan uygulama **7 gün** çalışır; süre dolunca 3. adımın sonundaki ▶ tekrarlanır. iOS 15 ve üstü gerekir.

**1. Mac'i hazırla (bir kez)**
1. App Store'dan **Xcode**'u kur, bir kez aç ve ek bileşenleri kabul et.
2. **Homebrew**'u kur: brew.sh sitesindeki komutu yapıştır ve "Next steps" komutlarını çalıştır.
3. Terminal'de:
   ```
   brew install git python cocoapods
   brew install --cask flutter
   xcodebuild -downloadPlatform iOS
   cd ~/Desktop
   git clone https://github.com/senabalcii/cdtp.git
   cd cdtp
   python3 -m venv .venv
   source .venv/bin/activate
   pip install -r tools/mock_robot/requirements.txt
   ```
4. `flutter doctor` çalıştır. **Flutter** ve **Xcode** satırları yeşil olmalı; Android uyarılarını geçebilirsin.

**2. Xcode projesini hazırla**
```
cd ~/Desktop/cdtp/app
git pull
flutter pub get
flutter build ios --config-only --no-codesign
cd ios
pod install
cd ..
open ios/Runner.xcworkspace
```
`--no-codesign` önemli. Onsuz komut "No valid code signing certificates" hatasıyla durur ve Podfile oluşmaz.

**3. İmza ayarları ve kurulum (ilk seferde)**
1. **Xcode → Settings… → Accounts** bölümünde sol alttaki **+** düğmesine bas, **Apple ID** seç ve giriş yap.
2. **Cmd+1** ile sol listeyi dosyalara çevir. En üstteki mavi simgeli **Runner**'a tıkla.
3. Ortadaki ince sütunda **TARGETS** altındaki **Runner**'ı seç. PROJECT altındakini değil; o seçiliyse aşağıdaki sekme görünmez.
4. **Signing & Capabilities** sekmesinde:
   - **Automatically manage signing** işaretli olsun.
   - **Team:** kendi adın ("Personal Team").
   - **Bundle Identifier:** sana özgü bir ad, örneğin `com.adinsoyadin.cdtp`.
5. **Product → Scheme → Edit Scheme… → Run → Info → Build Configuration: Release** seç ve **Close**'a bas. Debug kalırsa uygulama kablo çıkınca açılmaz.
6. iPhone'u **kabloyla** bağla, kilidini aç ve **Bu bilgisayara güven** de.
7. **Window → Devices and Simulators** penceresini aç. Telefonun adı (örneğin "Sena iPhone") görünmeli.
   - "Follow the instructions on … to complete pairing" yazıyorsa telefona bak, **Güven**'e bas ve şifreni gir.
   - "Copying shared cache symbols" yazıyorsa %100 olana kadar bekle. Bu sırada kabloyu çıkarma.
8. iPhone'da **Ayarlar → Gizlilik ve Güvenlik → (en alt) Geliştirici Modu**'nu aç. Bu seçenek telefon Xcode ile eşleşene kadar **görünmez**.
   - Açınca telefon yeniden başlar; açılınca **Aç** de.
9. Xcode'un üst çubuğunda cihaz alanına tıkla ve listede telefonun **adını** seç. "iPhone 17 Pro" gibi model adları simülatördür.
10. **▶**'ya bas. İlk derleme 5–15 dakika sürebilir.
11. İlk açılışta "Güvenilmeyen geliştirici" uyarısı çıkarsa **Ayarlar → Genel → VPN ve Aygıt Yönetimi** → kendi profilin → **Güven**.
12. Uygulamada **Kamera** ve **Bluetooth** izinlerini ver.

**Sonraki güncellemeler:** `cd ~/Desktop/cdtp && git pull`, ardından `cd app && flutter pub get`, Xcode'da ▶. Ayarlar kayıtlı kalır.

**4. Robotsuz deneme ortamı** (ayrıntı: C7)
```
cd ~/Desktop/cdtp
source .venv/bin/activate
python3 tools/mock_robot/mock_robot.py --sim
```
Tarayıcıda **http://localhost:8000**. Terminal için Bluetooth iznini ver.

## A3. Bilgisayar: Windows · Telefon: Android

**1. Uygulamayı telefona kur:** A1'in 1. adımıyla aynı (APK linki).

**2. Windows'u hazırla (bir kez, Windows 10/11)**
1. **Git**'i git-scm.com sitesinden kur.
2. **Python 3**'ü python.org sitesinden kur. Kurulumda **"Add python.exe to PATH"** kutusunu işaretle.
3. **PowerShell**'i aç:
   ```
   cd $HOME\Desktop
   git clone https://github.com/senabalcii/cdtp.git
   cd cdtp
   pip install -r tools\mock_robot\requirements.txt
   ```

**3. Robotsuz deneme ortamı** (ayrıntı: C7)
1. Bilgisayarda Bluetooth açık olmalı: **Ayarlar → Bluetooth ve cihazlar**.
2. PowerShell'de:
   ```
   cd $HOME\Desktop\cdtp
   git pull
   python tools\mock_robot\mock_robot.py --sim
   ```
3. Güvenlik duvarı sorarsa **İzin ver** de. Tarayıcıda **http://localhost:8000** adresini aç.

Bazı eski Bluetooth adaptörleri BLE yayınını desteklemez. Bu durumda sahte robot taramada görünmez; telefonda **Demo robotu** kullanılır (C7).

**4. Telefonsuz bakmak için (isteğe bağlı):**
1. **Android Studio**'yu kur ve **Virtual Device Manager**'da bir sanal telefon oluştur.
2. APK'yı sanal telefonun ekranına sürükle.
3. Emülatörde kamera ve Bluetooth yoktur; uygulamada **Demo robotu** ile gezilir.

## A4. Bilgisayar: Windows · Telefon: iPhone

**Uygulama Windows'tan iPhone'a kurulamaz**, çünkü iPhone uygulaması yalnız Mac'teki Xcode ile derlenir. Seçenekler:
- **Bir Mac'le kurmak:** Ekipten birinin Mac'iyle A2'yi izle. Kurulum 7 gün çalışır.
- **TestFlight:** Ücretli Apple Developer hesabı (yıllık 99 USD) ya da üniversitenin eğitim muafiyetiyle uygulama TestFlight'tan Mac'siz kurulabilir. Bunun için derleme iş akışının kurulması gerekir (geliştirici notları).
- **Android'le devam:** O zamana kadar ekipte bir Android telefonla A3'ü izle.

Windows bilgisayar yine de işe yarar: sahte robot ve ekran simülatörü Windows'ta da çalışır (A3'ün 2. ve 3. adımları).

---

# B. ESP32'ye bağlanma rehberi

## B1. Robot ne gönderiyor?
Veri akışı:

Eldiven → ESP-NOW → Robot ESP32 → **BLE** → telefon

- Robot ekibinin bildirdiği düzen (18.12.2026): tek bir servis var. Her değer ayrı bir karakteristikte, **UTF-8 metin** olarak gelir. Ölçülmeyen değer **`NA`** olur.
- Değerler değişince hemen, ayrıca yaklaşık **saniyede bir** gönderilir.
- **Servis:** `3c4a0001-8e6c-4a9f-9c48-7e83b16f4d20`. Aşağıdaki UUID'lerin hepsi `-8e6c-4a9f-9c48-7e83b16f4d20` ile biter.

| UUID başı | Değer | Örnek | Uygulamada |
|---|---|---|---|
| `3c4a0002` | Eldivenden alınan komut | `STOP`, `FORWARD`, `BACKWARD`, `LEFT`, `RIGHT` | "Sağa dön komutu alındı" |
| `3c4a0003` | Eldiven–robot bağlantısı | `LINK_OK`, `LINK_LOST`, `SENSOR_INVALID`, `WAIT_NEUTRAL` | "Eldiven–robot: Bağlı / Bağlantı yok" |
| `3c4a0004` | Pil gerilimi (V) | `11.84` ya da `NA` | "11,84 V" ya da "Ölçülmüyor" |
| `3c4a0005` | Eğim (°) | `3.5` ya da `NA` | "3,5°" ya da "Ölçülmüyor" |
| `3c4a0006` | Şarj durumu | `1` / `0` ya da `NA` | Şarj oluyor / Ölçülmüyor |
| `3c4a0007` | Kabul edilen paket sayısı | `1250` | Kayıtta |
| `3c4a0008` | Açılıştan beri ms | `42000` | **1 Hz ölçümü bununla** yapılır |
| `3c4a0009` | Son paketin yaşı (ms) | `35` ya da `NA` | Kayıtta |

Bu düzen uygulamada tek bir dosyada tanımlı: `app/lib/data/robot/robot_protocol.dart` (`RobotGatt`, `RobotAdapter`). Robot ekibi bir şeyi değiştirirse yalnız bu dosya güncellenir.

## B2. Bağlanmadan önce
1. ESP32 çalışıyor ve yayın yapıyor olmalı.
2. Telefonun **Bluetooth'u açık** olmalı. Android 11 ve altında **Konum** da açık olmalı.
3. ESP32'yi telefonun **kendi Bluetooth ayarlarından eşleştirme**. BLE'de eşleştirme gerekmez; sistemde eşleştirilmiş cihaz uygulamanın taramasında görünmeyebilir.
4. Başka bir telefon ya da uygulama (örneğin nRF Connect) ESP32'ye bağlıysa önce onu kapat. ESP32 genelde tek bağlantı kabul eder.
5. Telefonu robotun 1–2 m yakınına getir.

## B3. Bağlanma adımları
1. Uygulamayı aç. **Robota Bağlan** ekranında sağ üstteki **⚙ (Bağlantı ayarları)** simgesine dokun.
2. **Robotu tara**'ya bas. Uygulama Bluetooth izni isterse **İzin ver** de.
3. Listede robotun servisini yayınlayan cihazlar çıkar. ESP32'ye dokun; seçilen cihazın yanında ✓ görünür.
   - Robot listede çıkmazsa **Tüm Bluetooth cihazlarını göster**'i işaretleyip tekrar tara. ESP32 servis UUID'sini yayın paketine koymuyor olabilir; bunu robot ekibine bildir.
4. **Kaydet**'e bas. Ana ekranda **Bağlan**'a bas.
5. Bağlantı ayarları sadece bağlantı kesikken değiştirilebilir. Değiştirmek için önce **Bağlantıyı kes**'e bas.

## B4. Bağlandıktan sonra kontrol listesi
- [ ] Bağlantı durumu **"Bağlı · ~1,0 Hz"**. **Veri sıklığı** satırı 0,95–1,05 Hz civarında.
- [ ] Eldivenle bir komut verince ana panelde ve test ekranında **"… komutu alındı"** yazıyor.
- [ ] Eldiveni kapatınca **"Eldiven–robot: Bağlantı yok"** görünüyor. Telefonun bağlantısı ise "Bağlı" kalıyor; ikisi ayrı şeyler.
- [ ] `NA` gelen pil, eğim ve şarj **"Ölçülmüyor"** yazıyor; 0 ya da %0 yazmıyor.
- [ ] ESP32'yi kapatınca 2 saniye içinde bağlantı **"Koptu"** oluyor, değerler güncel gösterilmiyor.
- [ ] ESP32 açılınca uygulama kendiliğinden yeniden bağlanıyor.

## B5. Sorun giderme
| Sorun | Ne yapmalı |
|---|---|
| Taramada cihaz yok | Telefonun Bluetooth'u (Android ≤11'de Konum da) açık mı? Uygulamanın Bluetooth izni var mı (telefon ayarları → Uygulamalar → cdtp)? "Tüm Bluetooth cihazlarını göster"i dene. |
| Bağlanıyor ama hiç değer gelmiyor | ESP32 bildirimleri (NOTIFY) açık mı? Servis ve UUID'ler B1'deki tabloyla aynı mı? nRF Connect ile ESP32'ye bağlanıp karakteristikleri kontrol et. |
| Hz 1'den çok düşük | ESP32 `3c4a0008`'i her saniye göndermeli. Robot ekibine sor (ekip talepleri R4). |
| Şarj hiç başlamıyor | Şarj değeri `1/0`, `TRUE/FALSE` ya da `CHARGING` olmalı. Farklı bir değer gelirse uygulama tanımaz (R1). |
| Statik Denge ve Şarj görevleri hep "ölçülemedi" | Eğim ya da şarj `NA` geliyor. ESP32 bunları göndermeye başlayınca düzelir. |

Robot ekibine sorulacak açık sorular `docs/ekip-talepleri.md` dosyasında (R1–R6, M1–M6).

---

# C. Uygulamanın kurulumu ve kullanımı

## C1. İşaretçileri yazdır
1. `docs/cdtp-isaretciler.pdf` dosyasını **%100 ölçekle** yazdır; "sayfaya sığdır" kapalı olsun. **Mat kâğıt** kullan.
2. Her siyah karenin bir kenarını cetvelle ölç. Altı işaretçinin hepsi **6 cm** olmalı. Yazıcı küçülttüyse ölçtüğün değeri kalibrasyonda gireceksin.
3. Kesik çizgiden kes; etrafında en az 1 cm beyaz boşluk kalsın. Sert bir yüzeye (karton, köpük pano) düz yapıştır.

## C2. İşaretçileri yerleştir (6 işaretçi)
| Nerede | ID | Boyut |
|---|---|---|
| Robot **ön** yüz (ileri gittiği taraf) | 0 | 6 cm |
| Robot **sağ** yüz (robot ileri bakarken sağı) | 3 | 6 cm |
| Robot **arka** yüz | 4 | 6 cm |
| Robot **sol** yüz | 5 | 6 cm |
| Şarj istasyonu (kameraya bakan yüz) | 1 | 6 cm |
| İlaç kutusu (kameraya bakan yüz) | 2 | 6 cm |

- **Robotun dört işaretçisi:**
  - Dik dursun, **"↑ ÜST" kenarı yukarıda**.
  - Her biri yüzün yatay ortasında, dördü de **aynı yükseklikte**.
  - Yanlış yüze yapıştırılan işaretçi yönü 90° ya da 180° yanlış gösterir.
- **İstasyon işaretçisi:** Robot istasyona yerleşince bu işaretçiyi **kapatmamalı**; yerleşme noktasının yanına ya da robotun boyundan yükseğe koy. İstasyon testler boyunca yerinden oynamamalı.
- **Kutu işaretçisi:** Kutu robotun üstündeyken görünür olmalı. Robot dönünce görünmeyebilir. Bu durumda uygulama test sonunda "kutu düştü mü?" diye sorar.
- **Robotun yarım genişliği:** Uygulama, işaretçi yüzeyinden robotun merkezine olan mesafeyi şimdilik **10 cm** varsayıyor. Gerçek ölçüyü mekanik ekip bildirmeli (M6).

## C3. Telefonu yerleştir
- Telefon robotun **önünde**, başlangıç noktasından **1,5–2 m** uzakta (6 cm işaretçi daha uzakta küçük kalır ve mesafe ölçümü oynar), işaretçi yüksekliğinde dursun ve robota dik baksın.
- **Tripodla sabitle.** Test boyunca telefon kıpırdamamalı (şartname 5.2-1).
- Kadrajda robotun gideceği yol, istasyon ve kutu görünmeli.
- Işık eşit olsun. Robotun arkasında pencere ya da lamba olmasın.

## C4. Bağlan ve kalibre et
1. Robota bağlan (B3).
2. Ana panelde **Kalibre et**'e bas.
   1. **Telefonu yerleştir:** Önizlemede robot görünmeli. İşaretçi bulununca "İşaretçi bulundu ✓" yazar.
   2. **İşaretçi boyutu:** Ölçtüğün kenar uzunluğunu gir; normalde 6 cm. Bu değer bütün işaretçiler için kullanılır.
   3. **İstasyon:** Robotu istasyona yerleştir ve **İstasyon noktasını kaydet**'e bas.
   4. **Doğrula (önerilir):** **Başlangıcı işaretle**'ye bas, robotu tam **1 m** ilerlet. Ölçülen değer **0,95–1,05 m** arasında yeşil görünmeli.
   5. **Kaydet**.
3. Kalibrasyon saklanır; ana panelde ne zaman yapıldığı görünür. Telefonun ya da istasyonun yeri değişirse yeniden kalibre et. İstasyon 5 cm'den fazla kayarsa uygulama yeniden kalibrasyon ister.

## C5. Test yap
1. Ana panelde görevi seç:
   - **Statik Denge** (G1)
   - **Robot Yönlendirmesi** (G2; ileri ya da geri yönünü seç)
   - **Şarj Etme** (G3)
   - **Bütünleşik Görev** (G4)

   Her görevin kriterlerini görevin altındaki bağlantıdan okuyabilirsin.
2. Robot dengede ve hareketsizken **Testi Başlat**'a bas. Kamera kaydı ve süre sayacı başlar.
3. Robotu **eldivenle** sür. Uygulama robotu sürmez, sadece izler.
4. Test ekranında şunlar canlı görünür:
   - geçen süre,
   - kamera önizlemesi,
   - **Hareket** (Duruyor / İleri gidiyor / Dönüyor / Düştü …) ve **Yön** (Sola / Sağa / Düz),
   - pil, eğim, bağlantı ve eldiven komutu.
5. Görev tamamlanınca test **kendiliğinden biter** ("Görev tamamlandı"). Gerekirse **Testi Bitir**'i 1 saniye basılı tutarak elle bitir.
6. Kutu işaretçisi uzun süre görünmediyse "Kutu düştü mü?" sorusunu cevapla.
7. **Sonuç raporu** açılır: GEÇTİ ya da KALDI, kriter kriter gerekçeleri ve 🔒 mühür. Mühür, kaydın sonradan değiştirilmediğini gösterir.

**Final provası:** Ana paneldeki **Final provası (4 tekrar)** anahtarını aç. Dört testi arka arkaya yap; sonunda "x/4 Geçti" özeti çıkar. Şartname Ö5'te 4 bağımsız tekrar istiyor.

## C6. Raporlar
- Alttaki **Raporlar** sekmesinde bütün testler listelenir; göreve ve sonuca (Geçti/Kaldı) göre süzülebilir.
- Bir teste dokununca rapor açılır. **Paylaş** simgesiyle rapor (.txt), kayıt (.json) ve video gönderilebilir.
- Kayıtlar birbirine zincirlenir. Biri değiştirilirse ya da silinirse uygulama bunu "doğrulanamadı" olarak gösterir.

## C7. Robot yokken deneme
**a) Demo robotu: sadece telefon yeter, en kolayı**
- **⚙ Bağlantı ayarları → Demo robotu kullan → Bağlan**.
- Robot da kamera da uygulamanın içinde taklit edilir; bütün ekranlar gezilebilir.
- Ana paneldeki **Demo modu** anahtarı açılırsa sonraki test hatalı senaryoyla oynar ve KALDI sonucunu görürsün.

**b) Ekran simülatörü: kamera ve Bluetooth birlikte, gerçeğe en yakını**
1. Bilgisayarda `python3 tools/mock_robot/mock_robot.py --sim` çalıştır (Windows'ta `python …`). Tarayıcıda **http://localhost:8000** adresini aç ve tam ekran yap.
2. Sağ paneldeki **Ayar** bölümünde siyah çubuğu cetvelle tam **10 cm** yap; bunu bir kez yapman yeterli.
3. Telefonu ekranın önüne sabitle:
   - Arka kamera **kırmızı artıya** baksın, telefon ekrana **dik** dursun.
   - Kamerayla ekran arası mesafeyi ölç ve panele yaz (örneğin 40 cm).
4. Uygulamada **Robotu tara → CDTP-Mock → Kaydet → Bağlan**. Kalibrasyonda işaretçi boyutu 6 cm; robot başlangıçta istasyonda durur.
5. Uygulamada testi başlat, sonra simülatörde görevin düğmesine bas (G1–G4). Ok tuşlarıyla elle de sürebilirsin.
6. Hata düğmeleri: **Robotu düşür**, **Kutuyu düşür**, **Şarj geç başlasın**, **Eldiven bağlantısı kopsun**. Beklenen sonuçlar `tools/robot_sim/README.md` dosyasında.
7. Senaryoyu baştan almak için simülatörde **Başa al**'a bas.

## C8. Sık sorunlar
| Sorun | Ne yapmalı |
|---|---|
| "İşaretçi görünmüyor" | İşaretçi kadrajda mı? Işık yeterli mi, yansıma var mı? Telefon çok uzaksa (3 m+) yaklaştır. |
| 1 m doğrulaması tutmuyor | İşaretçi boyutunu doğru girdin mi? İşaretçi düz mü (kıvrık olmamalı)? Telefon test sırasında oynadı mı? |
| Robot dönünce yön kayboluyor | Dört yüzün hepsinde işaretçi var mı, ID'ler doğru yüzde mi (C2)? |
| Simülatörde mesafe yanlış | Ekran ölçeğini (10 cm çubuk) ve telefon–ekran mesafesini yeniden ayarla. Telefon ekrana dik olmalı. |
| iPhone'da uygulama 7 gün sonra açılmıyor | Ücretsiz hesap sınırı. Mac'te Xcode'dan yeniden ▶. |
| Kayıt başlamıyor, "yer yok" | Telefonda en az ~650 MB boş yer olmalı. 6 dakikalık 720p video ve kayıt dosyaları için gereken pay bu. |

---

# Ek: Devralan geliştirici için notlar

**Repo haritası**

| Yol | İçerik |
|---|---|
| `app/` | Flutter uygulaması (Android + iOS) |
| `app/lib/data/robot/` | Bluetooth bağlantısı, robot protokolü (tek adaptör dosyası) |
| `app/lib/domain/vision/` | ArUco tespiti (saf Dart), poz, küp birleştirme (`robot_body.dart`), hareket izleyici |
| `app/lib/domain/evaluation/` | Görev değerlendirme motoru |
| `app/lib/core/spec_config.dart` | Şartnamedeki bütün sayısal eşikler (kodda başka yerde sabit yok) |
| `tools/mock_robot/` | Sahte ESP32 (BLE) ve sahte robotun kendi testleri |
| `tools/robot_sim/` | Ekran simülatörü (tek HTML dosyası) |
| `tools/markers/make_pdf.py` | Yazdırılabilir işaretçi PDF'ini üretir |
| `docs/` | Şartname özeti, backlog, kararlar (ADR), ekip talepleri, durum, bu rehber |

**Belgeler**
- `CLAUDE.md`: Çalışma kuralları.
- `docs/decisions.md`: Teknik kararlar (ADR-001…018).
- `docs/backlog.md`: Maddeler ve kabul kriterleri.
- `docs/status.md`: Son durum.
- `docs/ekip-talepleri.md`: Diğer ekiplerden beklenenler.

**Derleme ve test**
- Her `push`ta GitHub Actions çalışır:
  - `app` iş akışı: `flutter analyze` ve `flutter test`.
  - `apk` iş akışı: APK derlemesi.
  - `mock-robot` iş akışı: Python testleri.
- `main`'e her gönderimde APK **en güncel sürüm** olarak yayımlanır (A1'deki link).
- Yerelde: `cd app && flutter test`; sahte robot için `cd tools/mock_robot && python -m pytest`.

**Açık işler**
- MD-7 ile MD-19 arasındaki maddeler `main`'de, ama **bağımsız inceleme ve testi bekliyor** (backlog'da "İncelemede").
- **OpenCV denemesi:** `feature/opencv-spike` dalında. ArUco tespitini OpenCV ile yapan bir alternatif var. Ölçüm sonuçları `docs/status.md`'de. Karar verilmedi: telefonda iki yöntemi karşılaştırıp seçmek gerekiyor.
- **Robot ekibinden beklenenler:** R1–R6 (şarj ve eğim değer biçimi, pil aralığı, 1 Hz, reklam ve cihaz adı, düşme bilgisi) ve M1–M6 (işaretçiler, yarım genişlik).
- **PDF rapor yok:** Rapor şimdilik .txt ve .json olarak paylaşılıyor.
- **iOS TestFlight:** Apple Developer hesabı olursa bulutta derleme iş akışı kurulabilir.
- **Android release sürümü:** Kamera eklentisindeki bir lint hatası release derlemesini durduruyordu. Bu hata `feature/opencv-spike` dalında atlatıldı; o düzeltme `main`'e de alınmalı.
