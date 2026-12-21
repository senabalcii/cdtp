# Kurulum Rehberi (telefon ve bilgisayar)

CDTP mobil değerlendirme uygulamasını kendi telefonuna ve bilgisayarına kurmak için. Depo herkese açık; GitHub hesabı gerekmez.

## Hangi yol sana uygun?

| Elindeki | Telefona kurulum | Bilgisayarda yapabileceğin |
|---|---|---|
| Android telefon | APK'yı indir ve kur (bilgisayar gerekmez) | – |
| iPhone | Yalnız Mac ve kabloyla kurulur | – |
| Mac | iPhone'a kurar | iPhone simülatörü, sahte robot, ekran simülatörü |
| Windows | Android'e APK ile kurar, iPhone'a kuramaz | Android emülatörü, sahte robot, ekran simülatörü |
| Linux | Android'e APK ile kurar | Sahte robot, ekran simülatörü |

---

## 1. Telefon

### 1.1 Android (Android 7.0 ve üstü)

1. Telefondan şu linki aç; en güncel sürüm iner:
   **https://github.com/senabalcii/cdtp/releases/latest/download/cdtp.apk**
2. İnen **cdtp.apk** dosyasını aç. "Bilinmeyen uygulamaları yükle" uyarısı çıkarsa:
   - **Ayarlar**'a dokun,
   - tarayıcın için (Chrome vb.) izni aç,
   - geri gelip **Yükle**'ye bas.
3. Uygulamayı açınca istenen izinleri ver:
   - **Kamera:** robotu izlemek için.
   - **Yakındaki cihazlar (Bluetooth):** robota bağlanmak için. Bu izin Android 12 ve üstünde istenir.
   - **Konum:** Yalnız Android 11 ve altında Bluetooth taraması için gerekir. Bu sürümlerde tarama sırasında telefonun **Konum** ayarı da açık olmalı.

Güncelleme için aynı linkten yeni APK'yı indirip kurman yeterli; eski sürümün üstüne kurulur, kayıtlar silinmez.

### 1.2 iPhone (iOS 15 ve üstü)

Apple, uygulamaların App Store dışından indirilip kurulmasına izin vermiyor. Kurulum bir **Mac** ve **kabloyla** yapılır (bkz. 2.1). Ücretsiz Apple kimliğiyle kurulan uygulama **7 gün** çalışır; sonra Mac'ten yeniden kurulur.

Mac'te 2.1'deki kurulum bittikten sonra:

1. iPhone'u kabloyla Mac'e bağla, telefonda **Bu bilgisayara güven** de.
2. iPhone'da **Ayarlar → Gizlilik ve Güvenlik → Geliştirici Modu**'nu aç. Telefon yeniden başlar.
3. Mac'te Terminal'de:
   ```
   cd ~/cdtp/app
   git pull
   flutter pub get
   cd ios && pod install && cd ..
   open ios/Runner.xcworkspace
   ```
4. Xcode'da **Settings → Accounts → +** ile Apple kimliğinle giriş yap.
5. Soldan **Runner**'ı, sonra **Signing & Capabilities** sekmesini seç:
   - **Team:** kendi adın ("Personal Team").
   - **Bundle Identifier:** sana özgü bir ad, örneğin `com.adinsoyadin.cdtp`.
6. **Product → Scheme → Edit Scheme → Run → Build Configuration: Release** seç. Bu olmazsa uygulama kabloyu çıkarınca açılmaz.
7. Üstteki cihaz listesinden iPhone'u seç ve ▶ düğmesine bas.
8. İlk açılışta iPhone'da **Ayarlar → Genel → VPN ve Aygıt Yönetimi** bölümünden kendi geliştirici profiline **Güven** de.
9. Uygulama açılınca **Kamera** ve **Bluetooth** izinlerini ver.

---

## 2. Bilgisayar

Bilgisayarda üç şey yapılabilir:
1. **Uygulamanın kendisini** bir telefon simülatöründe çalıştırmak. Simülatörde kamera ve Bluetooth yoktur; ekranlar **Demo robotu** ile gezilir.
2. **Sahte robotu** çalıştırmak. Sahte robot, robotun ESP32'sini Bluetooth ile taklit eder ve telefon ona bağlanır.
3. **Ekran simülatörünü** açmak. Ekranda hareket eden robot telefonla çekilir ve görüntü işleme denenir.

### 2.1 macOS

**Ortak araçlar (bir kez):**
1. **Homebrew**'u kur: brew.sh sitesindeki tek satırlık komutu Terminal'e yapıştır. Bitince ekrandaki "Next steps" komutlarını da çalıştır.
2. Gerekli programları kur:
   ```
   brew install git python
   ```
3. Projeyi indir:
   ```
   cd ~
   git clone https://github.com/senabalcii/cdtp.git
   ```

**Uygulamayı derlemek için (iPhone'a kurmak ya da simülatörde açmak):**
1. App Store'dan **Xcode**'u kur, bir kez aç, ek bileşenleri kabul et.
2. Terminal'de:
   ```
   brew install --cask flutter
   brew install cocoapods
   xcodebuild -downloadPlatform iOS
   flutter doctor
   ```
   `flutter doctor` çıktısında **Flutter** ve **Xcode** satırları yeşil olmalı; Android satırındaki uyarıları geçebilirsin.
3. Simülatörde açmak için:
   ```
   cd ~/cdtp/app
   flutter pub get
   flutter build ios --simulator --debug
   open ios/Runner.xcworkspace
   ```
   Xcode'da bir simülatör seçip (örneğin iPhone 16) ▶'ya bas. Uygulamada **Ayarlar → Bağlantı ayarları → Demo robotu kullan**.

**Sahte robot ve ekran simülatörü:**
```
cd ~/cdtp
pip3 install -r tools/mock_robot/requirements.txt
python3 tools/mock_robot/mock_robot.py          # yalnız sahte Bluetooth robotu
python3 tools/mock_robot/mock_robot.py --sim    # + ekran simülatörü (http://localhost:8000)
```
İlk çalıştırmada macOS, Terminal için Bluetooth izni ister: **İzin Ver**. İzin penceresi çıkmazsa izni **Sistem Ayarları → Gizlilik ve Güvenlik → Bluetooth** bölümünden Terminal'e ver.

### 2.2 Windows (10 / 11)

iPhone için derleme Windows'ta yapılamaz. Android telefona APK ile kurulur (bkz. 1.1).

**Ortak araçlar (bir kez):**
1. **Git**'i git-scm.com sitesinden kur.
2. **Python 3**'ü python.org sitesinden kur. Kurulumda **"Add python.exe to PATH"** kutusunu işaretle.
3. **PowerShell**'i aç ve projeyi indir:
   ```
   cd $HOME
   git clone https://github.com/senabalcii/cdtp.git
   ```

**Sahte robot ve ekran simülatörü:**
```
cd $HOME\cdtp
pip install -r tools\mock_robot\requirements.txt
python tools\mock_robot\mock_robot.py --sim
```
Bilgisayarda Bluetooth olmalı ve açık olmalı (**Ayarlar → Bluetooth ve cihazlar**). Ekran simülatörü tarayıcıda **http://localhost:8000** adresinde açılır. Windows güvenlik duvarı izin sorarsa **İzin ver** de.

**Uygulamayı bilgisayarda görmek için (isteğe bağlı):**
1. **Android Studio**'yu developer.android.com/studio sitesinden kur.
2. **More Actions → Virtual Device Manager → Create device** ile bir sanal telefon oluştur ve başlat.
3. 1.1'deki **cdtp.apk** dosyasını sanal telefonun ekranına sürükle-bırak; uygulama kurulur.
4. Uygulamada **Bağlantı ayarları → Demo robotu kullan**. Sanal telefonda Bluetooth ve gerçek kamera yoktur.

### 2.3 Linux (Ubuntu vb.)

```
sudo apt install git python3 python3-pip bluez
git clone https://github.com/senabalcii/cdtp.git
cd cdtp
pip3 install -r tools/mock_robot/requirements.txt
python3 tools/mock_robot/mock_robot.py --sim
```
Bluetooth açık olmalı (`bluetoothctl power on`). Ekran simülatörü tarayıcıda **http://localhost:8000** adresinde açılır. Android emülatörü için Windows'taki Android Studio adımları aynen geçerli.

---

## 3. Robot olmadan denemenin üç yolu

| Yol | Gerekenler | Ne denenir |
|---|---|---|
| **Demo robotu** | Yalnız telefon (ya da simülatör/emülatör) | Bütün ekranlar ve akış. Robot ve kamera uygulamanın içinde taklit edilir. |
| **Sahte Bluetooth robotu** | Telefon + Bluetooth'lu bilgisayar | Bluetooth tarama ve bağlantı, canlı pil/eğim/şarj, eldiven komutu, 1 Hz |
| **Ekran simülatörü** (`--sim`) | Telefon + Bluetooth'lu bilgisayar + tripod | Yukarıdakilere ek olarak kameradan görüntü işleme: mesafe, yön, düşme, kutu, G1–G4 |

Ayrıntılar:
- Ekran simülatörü: `tools/robot_sim/README.md`
- Sahte robot: `tools/mock_robot/README.md`

## 4. Gerçek robota (ESP32) bağlanmak

1. ESP32'yi çalıştır ve telefonun 1–2 m yakınına getir.
2. ESP32'yi telefonun kendi Bluetooth ayarlarından **eşleştirme**. BLE'de buna gerek yok; eşleştirilen cihaz taramada görünmeyebilir.
3. Uygulamada **Ayarlar → Bağlantı ayarları → Robotu tara**. Listeden robotu seç, **Kaydet**'e, ardından ana ekranda **Bağlan**'a bas.
4. Robot listede çıkmazsa **Tüm Bluetooth cihazlarını göster**'i açıp tekrar tara.

## 5. Sık karşılaşılan sorunlar

| Sorun | Çözüm |
|---|---|
| Android "Uygulama yüklenmedi" | Eski sürüm başka bir bilgisayardan kurulduysa önce onu kaldır, sonra yeniden kur |
| Taramada hiçbir cihaz çıkmıyor | Telefonda Bluetooth açık mı? Android 11 ve altında **Konum** da açık olmalı. Uygulamanın Bluetooth iznini **Ayarlar → Uygulamalar → CDTP** bölümünden kontrol et. |
| iPhone'da "Güvenilmeyen geliştirici" | Ayarlar → Genel → VPN ve Aygıt Yönetimi → profil → **Güven** |
| iPhone'da uygulama 7 gün sonra açılmıyor | Ücretsiz hesap sınırı; Mac'ten Xcode ile yeniden ▶ |
| Xcode'da `pod install` hatası | `app/ios` klasöründe `pod install --repo-update` |
| `pip` "externally managed" hatası (macOS/Linux) | Önce sanal ortam aç: `python3 -m venv .venv && source .venv/bin/activate`, sonra pip komutunu tekrar çalıştır |
| Sahte robot taramada görünmüyor | Bilgisayarın Bluetooth'u açık mı? macOS'ta Terminal'in Bluetooth izni var mı? Başka bir terminalde sahte robot zaten çalışıyor olabilir. |
| Ekran simülatöründe mesafe yanlış ölçülüyor | Ekran ölçeğini (10 cm çubuk) ve telefon–ekran mesafesini yeniden ayarla; telefon ekrana dik ve kırmızı artıya bakmalı |
