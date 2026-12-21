# Kurulum Rehberi

Elindeki bilgisayar ve telefona uyan başlığı izle; her başlık kendi içinde eksiksizdir. Depo herkese açık, GitHub hesabı gerekmez.

Robot yokken denemenin üç yolu var:
- **Demo robotu:** yalnız telefon gerekir, bütün ekranlar gezilir.
- **Sahte Bluetooth robotu:** bilgisayar, robotun ESP32'sini taklit eder.
- **Ekran simülatörü:** bilgisayar ekranında hareket eden robot telefonla çekilir, görüntü işleme denenir.

---

## 1. Bilgisayar: Mac · Telefon: Android

### Telefona kurulum
1. Telefondan şu linki aç; en güncel sürüm iner:
   **https://github.com/senabalcii/cdtp/releases/latest/download/cdtp.apk**
2. **cdtp.apk**'yı aç. "Bilinmeyen uygulamaları yükle" uyarısı çıkarsa **Ayarlar**'a dokun, tarayıcın için izni aç, geri gelip **Yükle**'ye bas.
3. Uygulamayı açınca izinleri ver: **Kamera** ve **Yakındaki cihazlar (Bluetooth)**. Android 11 ve altında Bluetooth taraması için **Konum** izni de istenir; tarama sırasında telefonun Konum'u açık olmalı.

Android 7.0 ve üstü gerekir. Güncellemek için aynı linkten indirip kurman yeterli; kayıtlar silinmez.

### Mac'te kurulum (bir kez)
1. **Homebrew**: brew.sh sitesindeki tek satırlık komutu Terminal'e yapıştır. Bitince ekranda çıkan "Next steps" komutlarını da çalıştır.
2. Terminal'de:
   ```
   brew install git python
   cd ~
   git clone https://github.com/senabalcii/cdtp.git
   cd cdtp
   python3 -m venv .venv
   source .venv/bin/activate
   pip install -r tools/mock_robot/requirements.txt
   ```

### Robotsuz deneme
- **Demo robotu:** Uygulamada **Ayarlar → Bağlantı ayarları → Demo robotu kullan**.
- **Sahte robot ve ekran simülatörü:**
  ```
  cd ~/cdtp
  source .venv/bin/activate
  python3 tools/mock_robot/mock_robot.py --sim
  ```
  macOS ilk seferde Terminal için Bluetooth izni ister: **İzin Ver**. İzin penceresi çıkmazsa **Sistem Ayarları → Gizlilik ve Güvenlik → Bluetooth**'tan Terminal'i aç.

  Tarayıcıda **http://localhost:8000** adresini aç; nasıl kullanılacağı `tools/robot_sim/README.md`'de. Uygulamada **Robotu tara → CDTP-Mock → Kaydet → Bağlan**.

### Gerçek robota (ESP32) bağlanma
1. ESP32'yi çalıştır ve telefonun 1–2 m yakınına getir. Telefonun kendi Bluetooth ayarlarından **eşleştirme**.
2. Uygulamada **Ayarlar → Bağlantı ayarları → Robotu tara**'ya bas. Robotu seç, **Kaydet**'e, ardından **Bağlan**'a bas.
3. Listede çıkmazsa **Tüm Bluetooth cihazlarını göster**'i açıp tekrar tara.

### Sorun olursa
| Sorun | Çözüm |
|---|---|
| "Uygulama yüklenmedi" | Eski sürümü kaldırıp yeniden kur |
| Taramada cihaz yok | Telefonun Bluetooth'u açık mı? Android 11 ve altında Konum da açık olmalı. Uygulama izinlerini kontrol et |
| CDTP-Mock görünmüyor | Mac'in Bluetooth'u açık mı? Terminal'in Bluetooth izni var mı? |

---

## 2. Bilgisayar: Mac · Telefon: iPhone

Apple, App Store dışından indirilen uygulamaya izin vermez. Uygulama Mac'ten kabloyla kurulur ve ücretsiz Apple kimliğiyle **7 gün** çalışır; sonra 4. adım (▶) tekrarlanır. iOS 15 ve üstü gerekir.

### Mac'te kurulum (bir kez)
1. App Store'dan **Xcode**'u kur, bir kez aç, ek bileşenleri kabul et.
2. **Homebrew**: brew.sh sitesindeki komutu Terminal'e yapıştır ve "Next steps" komutlarını çalıştır.
3. Terminal'de:
   ```
   brew install git python cocoapods
   brew install --cask flutter
   xcodebuild -downloadPlatform iOS
   cd ~
   git clone https://github.com/senabalcii/cdtp.git
   cd cdtp
   python3 -m venv .venv
   source .venv/bin/activate
   pip install -r tools/mock_robot/requirements.txt
   ```
4. `flutter doctor` çalıştır. **Flutter** ve **Xcode** satırları yeşil olmalı; Android uyarılarını geçebilirsin.

### Telefona kurulum
1. iPhone'u kabloyla Mac'e bağla ve telefonda **Bu bilgisayara güven** de.
2. iPhone'da **Ayarlar → Gizlilik ve Güvenlik → Geliştirici Modu**'nu aç. Telefon yeniden başlar.
3. Mac'te Terminal'de:
   ```
   cd ~/cdtp/app
   git pull
   flutter pub get
   flutter build ios --config-only
   cd ios && pod install && cd ..
   open ios/Runner.xcworkspace
   ```
4. Xcode'da şunları yap:
   - **Settings → Accounts → +** ile Apple kimliğinle giriş yap.
   - Soldan **Runner → Signing & Capabilities**:
     - **Team:** kendi adın ("Personal Team")
     - **Bundle Identifier:** sana özgü bir ad, örneğin `com.adinsoyadin.cdtp`
   - **Product → Scheme → Edit Scheme → Run → Build Configuration: Release**. Bu olmazsa uygulama kablo çıkınca açılmaz.
   - Üstten iPhone'u seç ve ▶'ya bas.
5. İlk açılışta iPhone'da **Ayarlar → Genel → VPN ve Aygıt Yönetimi** → kendi profilin → **Güven**.
6. Uygulamada **Kamera** ve **Bluetooth** izinlerini ver.

### Robotsuz deneme
- **Demo robotu:** **Ayarlar → Bağlantı ayarları → Demo robotu kullan**.
- **Sahte robot ve ekran simülatörü:**
  ```
  cd ~/cdtp
  source .venv/bin/activate
  python3 tools/mock_robot/mock_robot.py --sim
  ```
  Terminal'e Bluetooth izni ver. Tarayıcıda **http://localhost:8000** adresini aç (`tools/robot_sim/README.md`). Uygulamada **Robotu tara → CDTP-Mock → Kaydet → Bağlan**.
- **iPhone simülatörü (telefonsuz):** Xcode'da cihaz olarak bir simülatör seçip ▶'ya bas. Simülatörde kamera ve Bluetooth yoktur; **Demo robotu** ile gezilir.

### Gerçek robota (ESP32) bağlanma
1. ESP32'yi çalıştır ve iPhone'un yakınına getir. iPhone'un Bluetooth ayarlarından **eşleştirme**.
2. Uygulamada **Robotu tara**'ya bas. Robotu seç, **Kaydet**'e, ardından **Bağlan**'a bas. Robot listede çıkmazsa **Tüm Bluetooth cihazlarını göster**'i aç.

### Sorun olursa
| Sorun | Çözüm |
|---|---|
| "Güvenilmeyen geliştirici" | VPN ve Aygıt Yönetimi → profil → **Güven** |
| 7 gün sonra açılmıyor | Xcode'da yeniden ▶ |
| `pod install` hatası | `app/ios` içinde `pod install --repo-update` |
| Taramada cihaz yok | **Ayarlar → CDTP → Bluetooth** izni açık mı? |

---

## 3. Bilgisayar: Windows · Telefon: Android

### Telefona kurulum
1. Telefondan şu linki aç:
   **https://github.com/senabalcii/cdtp/releases/latest/download/cdtp.apk**
2. **cdtp.apk**'yı aç ve kur. Bilinmeyen kaynak uyarısında tarayıcıya izin ver.
3. İzinleri ver: **Kamera** ve **Yakındaki cihazlar (Bluetooth)**. Android 11 ve altında **Konum** da istenir ve tarama sırasında açık olmalı.

### Windows'ta kurulum (bir kez, Windows 10/11)
1. **Git**'i git-scm.com sitesinden kur.
2. **Python 3**'ü python.org sitesinden kur. Kurulumda **"Add python.exe to PATH"** kutusunu işaretle.
3. **PowerShell**'i aç:
   ```
   cd $HOME
   git clone https://github.com/senabalcii/cdtp.git
   cd cdtp
   pip install -r tools\mock_robot\requirements.txt
   ```

### Robotsuz deneme
- **Demo robotu:** **Ayarlar → Bağlantı ayarları → Demo robotu kullan**.
- **Sahte robot ve ekran simülatörü:** Bilgisayarda Bluetooth açık olmalı (**Ayarlar → Bluetooth ve cihazlar**).
  ```
  cd $HOME\cdtp
  python tools\mock_robot\mock_robot.py --sim
  ```
  Güvenlik duvarı sorarsa **İzin ver** de. Tarayıcıda **http://localhost:8000** adresini aç (`tools/robot_sim/README.md`). Uygulamada **Robotu tara → CDTP-Mock → Kaydet → Bağlan**.
- **Android emülatörü (telefonsuz, isteğe bağlı):**
  1. **Android Studio**'yu developer.android.com/studio sitesinden kur.
  2. **More Actions → Virtual Device Manager → Create device** ile sanal telefon oluştur ve başlat.
  3. APK'yı sanal telefonun ekranına sürükle.
  4. **Demo robotu** ile gez. Emülatörde Bluetooth yoktur.

### Gerçek robota (ESP32) bağlanma
1. ESP32'yi çalıştır ve telefonun yakınına getir. Telefonun Bluetooth ayarlarından **eşleştirme**.
2. Uygulamada **Robotu tara**'ya bas. Robotu seç, **Kaydet**'e, ardından **Bağlan**'a bas. Robot listede çıkmazsa **Tüm Bluetooth cihazlarını göster**'i aç.

### Sorun olursa
| Sorun | Çözüm |
|---|---|
| `python` bulunamadı | Python'u "Add to PATH" işaretli olarak yeniden kur, PowerShell'i kapatıp aç |
| CDTP-Mock görünmüyor | Bilgisayarın Bluetooth'u açık mı? Bluetooth LE yayınını desteklemeyen bazı eski adaptörlerde sahte robot çalışmaz |
| Taramada cihaz yok | Telefonun Bluetooth'u (Android 11 ve altında Konum da) açık mı? |

---

## 4. Bilgisayar: Windows · Telefon: iPhone

**Uygulama Windows'tan iPhone'a kurulamaz.** iPhone uygulaması yalnız bir Mac'teki Xcode ile derlenir. Seçenekler:
- **Bir Mac bul:** Ekipten birinin Mac'iyle 2. başlıktaki adımları izle. Kurulum 7 gün çalışır.
- **TestFlight:** Ücretli Apple Developer hesabı (yıllık 99 USD) ya da üniversitenin eğitim muafiyetiyle uygulama, Mac olmadan TestFlight uygulamasından kurulabilir. Hesap açılırsa derleme bulutta yapılacak şekilde ayarlanır.
- **O zamana kadar:** Ekipte bir Android telefonla 3. başlığı izle.

Windows bilgisayar yine de işe yarar. Sahte robot ve ekran simülatörü Windows'ta çalışır (3. başlıktaki "Windows'ta kurulum" ve "Robotsuz deneme"). iPhone'a uygulama başka bir yoldan kurulduysa, bu iPhone Windows'taki sahte robota Bluetooth ile bağlanabilir ve ekran simülatörünü çekebilir.
