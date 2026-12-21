# Backlog

Sahibi: PO rolü. Format ve kurallar: `.claude/skills/po/SKILL.md`.
Öncelik: **P0** puan için zorunlu · **P1** güvenilirlik/kullanılabilirlik · **P2** ekstra.

## Özet

| ID | Başlık | Öncelik | Şartname | Durum |
|---|---|---|---|---|
| MD-1 | Proje iskeleti ve şartname yapılandırması | P0 | – | Bitti |
| MD-2 | Sahte robot sunucusu | P0 | Ö4-1 | Bitti |
| MD-3 | Robota bağlanma ve bağlantı takibi | P0 | Ö4-1, 5.2 | Bitti |
| MD-4 | Canlı şarj ve eğim paneli | P0 | Ö4-1 | Bitti |
| MD-5 | Görev seçimi ve test akışı (Başlat/Bitir, sayaç) | P0 | 5.2 | Bitti |
| MD-6 | Kamera kaydı ve kare akışı | P0 | Ö4-2, Ö4-4 | Bitti |
| MD-7 | Kalibrasyon: alan ve ölçek ayarı | P0 | Ö4-2 | İncelemede |
| MD-8 | ArUco ile konum, mesafe ve yön takibi | P0 | Ö4-2 | Geliştiriliyor |
| MD-9 | Canlı hareket ve yön sınıflandırması | P0 | Ö4-2 | İncelemede |
| MD-10 | Görev değerlendirme motoru (geçti/kaldı) | P0 | Ö4-3 | İncelemede |
| MD-11 | Değiştirilemez test kaydı ve rapor | P0 | Ö4-4, Ö5 | İncelemede |
| MD-12 | Geçmiş testler ve dışa aktarma | P1 | Ö4-4 | İncelemede |
| MD-13 | Otomatik bitiş koşulu tespiti | P1 | 5.2 | İncelemede |
| MD-14 | Final provası modu (4 tekrar) | P1 | Ö5 | İncelemede |
| MD-15 | Test cihazına kurulum (APK / TestFlight) | P1 | – | İncelemede |
| MD-16 | Sahte robot: yön açısı, şarj olayı, saat eşlemesi | P0 | Ö4-1, G3 | Bitti |
| MD-17 | Bağlantı ayarları ekranı ve protokol adaptörü | P0 | Ö4-1 | Bitti (MD-18 ile değişti) |
| MD-18 | Robot bağlantısı Bluetooth LE (robot ekibinin GATT düzeni) | P0 | Ö4-1 | İncelemede |
| MD-19 | Robot küp: dört yüzde işaretçi | P0 | Ö4-2 | İncelemede |

**Önerilen sıra:** MD-1 → MD-2 → MD-16 → MD-3 → MD-4 → MD-5 → MD-6 → MD-7 → MD-8 → MD-9 → MD-10 → MD-11, ardından P1'ler.
Gerekçe: Bağlantı ve canlı veri (Ö4-1) robot olmadan mock ile hemen bitirilebilir; kamera tarafı en riskli kısım olduğu için 7–10. haftadan önce başlamalı.

---

### MD-1 Proje iskeleti ve şartname yapılandırması
- **Durum:** Bitti
- **Öncelik:** P0
- **Şartname:** Altyapı
- **Hikâye:** Geliştirici olarak çalışan bir Flutter iskeleti ve tek yerde toplanmış şartname eşikleri istiyorum, böylece tüm özellikler aynı temelde ve aynı sayılarla geliştirilsin.
- **Kabul kriterleri:**
  - [ ] `app/` altında Android ve iOS hedefli Flutter projesi; `flutter analyze` ve `flutter test` temiz.
  - [ ] `spec_config.dart` içinde: 1 Hz, 2 s kopma, ±2 s, 0,8–1,2 m, 30 s denge, 5 s şarj tespiti.
  - [ ] Türkçe arayüz, açık/koyu tema.
  - [ ] GitHub Actions: her PR'da analyze + test çalışır.
- **Bağımlılık:** –

### MD-2 Sahte robot sunucusu
- **Durum:** Bitti
- **Öncelik:** P0
- **Şartname:** Ö4-1 (dolaylı)
- **Hikâye:** Geliştirici ve tester olarak robot donanımı olmadan protokolü birebir taklit eden bir sunucu istiyorum, böylece uygulamayı robot hazır olmadan geliştirip test edebilelim.
- **Kabul kriterleri:**
  - [ ] Test için yer tutucu biçimde `hello` ve 1 Hz `telemetry` gönderir, `ping`'e `pong` döner.
  - [ ] Senaryolar komut satırından seçilebilir: normal, 3 s kopma, bozuk JSON, şarj başlangıcı, yüksek eğim/düşme.
  - [ ] Bilgisayarda tek komutla çalışır; telefon aynı ağdan bağlanabilir.
- **Bağımlılık:** –

### MD-3 Robota bağlanma ve bağlantı takibi
- **Durum:** Bitti
- **Öncelik:** P0
- **Şartname:** Ö4-1, 5.2 (bağlantı doğrulama, 2 s kopmama)
- **Hikâye:** Test yapan kullanıcı olarak robota Wi-Fi üzerinden bağlanıp bağlantının sağlıklı olduğunu görmek istiyorum, böylece teste güvenle başlayabileyim.
- **Kabul kriterleri:**
  - [ ] Robot adresi girilebilir ve hatırlanır (MD-17 ile: varsayılan yok, Ayarlar ekranından).
  - [ ] Bağlantı durumu ekranda: Bağlı / Zayıf (>1,5 s veri yok) / Koptu (>2 s).
  - [ ] Kopmada otomatik yeniden bağlanma; mock'un 3 s kopma senaryosunda 2 s içinde "Koptu" görünür, sunucu dönünce kendiliğinden "Bağlı" olur.
  - [ ] Gelen mesaj sıklığı (Hz) ve kayıp `seq` sayısı görünür.
  - [ ] Uygulamada robota hareket komutu gönderen bir kontrol yoktur.
- **Bağımlılık:** MD-1, MD-2.
- **Not (inceleme Ö4):** S1'de hata kartı + "Tekrar dene", buton içi dönen gösterge ve ayrı port alanı henüz yok; MD-4 ile ekranlar yenilenirken eklenecek.

### MD-4 Canlı şarj ve eğim paneli
- **Durum:** Bitti
- **Öncelik:** P0
- **Şartname:** Ö4-1
- **Hikâye:** Test yapan kullanıcı olarak robotun pil düzeyini, şarj olup olmadığını ve eğim açısını canlı görmek istiyorum, böylece jüriye robotun durumunu gösterebileyim.
- **Kabul kriterleri:**
  - [ ] Pil yüzdesi, "Şarj oluyor" göstergesi ve eğim (derece, 1 ondalık) her yeni telemetride en geç 200 ms içinde güncellenir.
  - [ ] Eğim görsel bir gösterge (ibre/çubuk) ile de gösterilir.
  - [ ] Veri bayatsa (>2 s) değerler gri ve "bağlantı yok" etiketli gösterilir.
  - [ ] Ekran 1,5 m uzaktan okunabilir büyüklükte (tasarımda doğrulanır).
- **Bağımlılık:** MD-3

### MD-5 Görev seçimi ve test akışı
- **Durum:** Bitti
- **Öncelik:** P0
- **Şartname:** 5.2 (görev seçimi, Başlat/Bitir, sayaç)
- **Hikâye:** Test yapan kullanıcı olarak dört görevden birini seçip "Testi Başlat" ve "Testi Bitir" ile testi yönetmek istiyorum, böylece her görev şartnamedeki akışla kaydedilsin.
- **Kabul kriterleri:**
  - [ ] Görev listesi: Statik Denge, Robot Yönlendirmesi, Şarj Etme, Bütünleşik Görev; her birinin başarı metriği seçim ekranında yazılı.
  - [ ] Robot bağlı değilse "Testi Başlat" pasif ve nedeni yazılı.
  - [ ] "Testi Başlat" anında başlangıç zaman damgası alınır ve kamera kaydı başlar.
  - [ ] Test sırasında geçen süre sayacı (0,1 s çözünürlük), canlı şarj/eğim ve kamera önizlemesi görünür.
  - [ ] "Testi Bitir" yanlışlıkla basılmaya karşı korumalı (basılı tut veya onay).
  - [ ] Robot Yönlendirmesi seçilince beklenen yön (İleri / Geri) seçilir; seçim rapora yazılır.
  - [ ] S2b Görev Kriterleri ekranı: seçili görevin kriterleri, eşikleri, kaynakları ve etiketleri `spec_config.dart`'tan okunarak gösterilir.
  - [ ] Kalibrasyon yokken yalnız Statik Denge başlatılabilir; diğerlerinde Başlat pasif, neden yazılı.
- **Bağımlılık:** MD-3, MD-4, MD-6

### MD-6 Kamera kaydı ve kare akışı
- **Durum:** Bitti (telefon denemesi MD-15 kurulumuyla: `docs/test-plans/MD-6-manual.md`) (inceleme onaylı; manuel test bekliyor: `docs/test-plans/MD-6-manual.md`)
- **Öncelik:** P0
- **Şartname:** Ö4-2, Ö4-4 (video kaydı)
- **Hikâye:** Test yapan kullanıcı olarak test boyunca videonun kaydedilmesini ve aynı anda görüntünün analiz edilmesini istiyorum, böylece hem kanıt hem ölçüm elde edileyim.
- **Kabul kriterleri:**
  - [ ] Kamera izni istenir; reddedilirse açıklama ve ayarlara yönlendirme gösterilir.
  - [ ] Test boyunca video kaydı (en az 720p) ve eşzamanlı olarak analiz için ≥15 fps kare akışı.
  - [ ] Her video karesi test başlangıcına göre zaman damgasıyla eşlenebilir.
  - [ ] 6 dakikalık test (G4 zaman aşımı + bitiş payı) kesintisiz kaydedilir; depolama yetersizse test başlamadan uyarılır.
- **Bağımlılık:** MD-1
- **Notlar:** Teknik risk: Flutter'da kayıt ve kare akışının aynı anda çalışması platforma göre farklılık gösterebilir; Developer ilk iş bunu doğrular.

### MD-7 Kalibrasyon: alan ve ölçek ayarı
- **Durum:** İncelemede
- **Öncelik:** P0
- **Şartname:** Ö4-2 (mesafe ölçümü için ön koşul)
- **Hikâye:** Test yapan kullanıcı olarak telefonu yerleştirdikten sonra hızlı bir kalibrasyon yapmak istiyorum, böylece mesafe ölçümleri doğru olsun.
- **Kabul kriterleri:**
  - [ ] Kalibrasyon ekranı robotun işaretçisini kamerada bulur ve "hazır" der.
  - [ ] İşaretçi kenar uzunluğu ayarlanabilir (varsayılan 10 cm).
  - [ ] Bilinen 1,00 m'lik bir hareketle doğrulama adımı: ölçülen değer ekranda gösterilir.
  - [ ] Kalibrasyon yapılmadan test başlatılırsa uyarı verilir.
  - [ ] İstasyon adımı: istasyon işaretçisi (ID 1) bulunur; robot istasyona yerleşmiş haldeyken robot işaretçisinin konumu İstasyon noktası olarak kaydedilir (T6); istasyon işaretçisi sonradan kayarsa uyarı. G3/G4 için zorunlu.
  - [ ] Kamera iç parametreleri: cihaz modeline göre varsayılan değerler, gerekirse tek seferlik kalibrasyon; mesafe doğrulama adımı (1,00 m) ±0,05 m içinde.
- **Bağımlılık:** MD-6, MD-8

### MD-8 ArUco ile konum, mesafe ve yön takibi
- **Durum:** Geliştiriliyor (inceleme: 7 zorunlu bulgu, `docs/reviews/MD-8.md`; test: `docs/test-reports/MD-8.md`)
- **Öncelik:** P0
- **Şartname:** Ö4-2
- **Hikâye:** Değerlendirici olarak robotun konumunun ve kat ettiği mesafenin kameradan ölçülmesini istiyorum, böylece 0,8–1,2 m şartı otomatik doğrulansın.
- **Kabul kriterleri:**
  - [ ] Her analiz karesinde işaretçinin konumu (m) ve yönelimi (derece) hesaplanır.
  - [ ] Örnek test videolarında 1,0 m'lik harekette ölçüm hatası ≤ ±5 cm.
  - [ ] İşaretçi kısa süre (<1 s) kaybolursa takip sürer; uzun kayıp ekranda uyarı olarak görünür ve kayda yazılır.
  - [ ] Ölçümler zaman damgasıyla test kaydına yazılır.
  - [ ] Kutu işaretçisi (ID 2) robot işaretçisine göre izlenir; T9 (> 0,20 m ayrılma = düştü, 0,10–0,20 m = uyarı) uygulanır.
  - [ ] Hareketsizlik (T1, yalnız kamera, t'de biten 1 s pencere), hareket başladı (T2) ve işaretçi kaybı (T12) olayları üretilir.
  - [ ] Gerçek robotla ölçüm: robot dengede dururken 2–3 m'den işaretçi konum oynaması (denge salınımı + ArUco gürültüsü) ölçülür ve rapora yazılır; 1 s'de 0,03 m'yi (T1) aşıyorsa eşik Sena onayıyla güncellenir (inceleme W1).
- **Bağımlılık:** MD-6. Mekanik ekipten işaretçinin robot üzerindeki yeri.

### MD-9 Canlı hareket ve yön sınıflandırması
- **Durum:** İncelemede
- **Öncelik:** P0
- **Şartname:** Ö4-2, 5.2 (hareket: hareket ediyor / dönüyor / statik denge / toparlanma; yön: ileri / geri / sağ / sol)
- **Hikâye:** Test yapan kullanıcı olarak robotun ne yaptığını ekranda anlık görmek istiyorum, böylece jüri hareketin doğru algılandığını görsün.
- **Kabul kriterleri:**
  - [ ] Hareket durumu: Statik denge / Hareket ediyor / Dönüyor / Toparlanıyor; kameradan (ve destek olarak eğimden) belirlenir.
  - [ ] Yön: İleri / Geri / Sağa / Sola.
  - [ ] Durum değişikliği en geç 0,5 s içinde ekrana yansır.
  - [ ] Örnek videolarda etiketlenmiş durumlarla ≥%90 uyum.
- **Bağımlılık:** MD-8

### MD-10 Görev değerlendirme motoru
- **Durum:** İncelemede
- **Öncelik:** P0
- **Şartname:** Ö4-3, 5.2 (otomatik geçti/kaldı)
- **Hikâye:** Değerlendirici olarak test bittiğinde seçilen görevin otomatik geçti/kaldı kararını gerekçesiyle görmek istiyorum, böylece karar tarafsız olsun.
- **Kabul kriterleri:**
  - [ ] Dört görevin değerlendirmesi `docs/task-criteria.md` **v2.4**'teki tanımlar (T0–T12), ölçümler ve eşiklerle **birebir** uygulanır (G1–G4) ve ortak kurallar (O1–O3 karar, O4 ölçülebilirlik, O5 bilgi) her görevde uygulanır.
  - [ ] Her kriter için rapora şu yazılır: ölçülen değer, eşik, kaynak (kamera / telemetri / saat / kullanıcı beyanı), etiket ([Ş] / [U] / [B]), sonuç (✓ / ✕ / ölçülemedi / bilgi).
  - [ ] O4 ölçülebilirlik: bağlantı kopması (T11) ya da işaretçi kaybı (T12) bir [Ş] veya [U] kriterinin dayandığı aralıkta olduysa ve kriter başka kaynaktan belirlenemiyorsa o kriter "ölçülemedi" olur, karar Kaldı, neden rapora yazılır.
  - [ ] Karar yalnızca [Ş] ve [U] kriterlerinden çıkar; [B] değerleri kararı etkilemez.
  - [ ] G4'te T2 → A4 → A5 sırası denetlenir; A1–A3 bilgi olarak raporlanır; her adımın zamanı rapora yazılır.
  - [ ] Yük durumu **otomatik** (kutu işaretçisi, T9). Kutu işaretçisi 2 s'den uzun görünmediyse durum "belirsiz" olur; test sonunda kullanıcı "Kutu robotta / Kutu düştü" seçer, seçim raporda **kullanıcı beyanı** olarak etiketlenir, mühürden sonra değiştirilemez.
  - [ ] Her eşik `spec_config.dart`'ta (varış yarıçapı `arrivalRadius` = 0,01 m dahil); [U] eşikleri tek yerden değiştirilebilir.
  - [ ] `docs/test-plans/task-criteria-scenarios.md`'deki senaryoların tamamı birim testi olarak geçer (sınır değerler dahil: G2 0,79 / 0,80 / 1,20 / 1,21 m; G3 Δ 5,0 / 5,1 s; G1 29,9 / 30,0 s; T10 44,9 / 45,0°).
- **Bağımlılık:** MD-4, MD-8, MD-9
- **Kararlar (Sena, 23.11.2026):** Kutu durumu kutu işaretçisiyle otomatik (önceki "kullanıcı işaretler" kararının yerine); yön açısı telemetriden; şarj başlangıcı olay mesajından; şartnameden sıkı eşikler yalnız bilgi.
- **Bağımlılık (ek):** MD-16. Robotun gerçek mesaj biçimi adaptörde karşılanır (ADR-008).

### MD-11 Değiştirilemez test kaydı ve rapor
- **Durum:** İncelemede
- **Öncelik:** P0
- **Şartname:** Ö4-4, Ö5
- **Hikâye:** Değerlendirici olarak her testin video, ölçümler ve kararla birlikte sonradan değiştirilemeyecek şekilde saklanmasını istiyorum, böylece sonuçlara güvenebileyim.
- **Kabul kriterleri:**
  - [ ] Test bitince otomatik rapor: görev, tarih-saat, süre, ölçümler, karar, video, telemetri günlüğü, bağlantı kopmaları.
  - [ ] Kayıt ve video SHA-256 özetiyle mühürlenir, kayıtlar zincirlenir (ADR-004).
  - [ ] Uygulamada sonucu düzenleme yolu yoktur; dosya dışarıdan değiştirilirse rapor "Bütünlük bozuk" gösterir.
  - [ ] Arka arkaya 4 test sorunsuz kaydedilir.
- **Bağımlılık:** MD-5, MD-6, MD-10
- **Tasarım notu (inceleme W3):** S6'nın Kaldı, G4 ve "ölçülemedi" / "yaklaşık şarj anı" varyantları geliştirmeden önce çizilecek.

### MD-12 Geçmiş testler ve dışa aktarma
- **Durum:** İncelemede
- **Öncelik:** P1
- **Şartname:** Ö4-4 (dolaylı)
- **Hikâye:** Ekip üyesi olarak geçmiş testleri listeleyip raporu PDF ve JSON olarak paylaşmak istiyorum, böylece proje raporunda kullanabileyim.
- **Kabul kriterleri:**
  - [ ] Tarih, görev ve karara göre liste ve filtre.
  - [ ] Rapor PDF + JSON + video olarak paylaşılabilir.
- **Bağımlılık:** MD-11

### MD-13 Otomatik bitiş koşulu tespiti
- **Durum:** İncelemede
- **Öncelik:** P1
- **Şartname:** 5.2 ("bitiş koşulunu otomatik tespit")
- **Hikâye:** Test yapan kullanıcı olarak görev tamamlanınca testin kendiliğinden bitmesini istiyorum, böylece süre ölçümü elle basmaya bağlı kalmasın.
- **Kabul kriterleri:**
  - [ ] Otomatik bitiş ve zaman aşımları `docs/task-criteria.md` v2.4'teki tabloya göre: G1 32 s (ölçüm 0–30 s); G2 mesafe ≥ 0,80 m iken 3 s hareketsiz, 60 s zaman aşımı; G3 şarj sonrası istasyonda hareketsiz olunan ilk an, zaman aşımı 60 s şarj başlangıcına; G4 A5, 300 s şarj başlangıcına.
  - [ ] Zaman aşımında sonuç Kaldı; tüm kriter satırları doldurulur; neden önceliği `task-criteria.md` G3'teki gibi (istasyonda değil → şarj başlamadı → zaman aşımı).
  - [ ] Canlı otomatik bitiş, değerlendirmeyle aynı filtrelenmiş (T0) konumları kullanır; G3/G4 en geç t_şarj + 5 s'de biter.
  - [ ] G2'de robot hareket etmeden ya da ara duraklarda (mesafe < 0,80 m) otomatik bitiş olmaz.
  - [ ] Elle "Testi Bitir" her zaman mümkün.
- **Bağımlılık:** MD-10

### MD-14 Final provası modu
- **Durum:** İncelemede
- **Öncelik:** P1
- **Şartname:** Ö5 (4 bağımsız tekrar)
- **Hikâye:** Ekip olarak bütünleşik görevi 4 kez arka arkaya kaydedip özetini görmek istiyorum, böylece final gününe hazır olalım.
- **Kabul kriterleri:**
  - [ ] "Prova" oturumu 4 testi gruplar, sonunda 4/4 özet gösterir.
- **Bağımlılık:** MD-11

### MD-15 Test cihazına kurulum
- **Durum:** İncelemede
- **Öncelik:** P1
- **Şartname:** –
- **Hikâye:** Ekip üyesi olarak uygulamayı kendi telefonuma kolayca kurmak istiyorum, böylece her sürümü deneyebileyim.
- **Kabul kriterleri:**
  - [ ] Her `main` güncellemesinde Android APK GitHub Actions ile üretilir ve indirilebilir.
  - [ ] iOS için kurulum yolu belgelenir (Mac ile yerel kurulum veya TestFlight).
  - [ ] Uygulama adı "CDTP Değerlendirme" (Android etiketi, iOS görünen ad) — MD-1 incelemesi Ö6.
  - [ ] Final öncesi Flutter sürümü CI'da sabitlenir ve `pubspec.yaml` SDK alt sınırı gerçek sürüme çekilir (şartname 4.1 dondurma) — MD-1 incelemesi Ö4.
- **Bağımlılık:** MD-1

### MD-16 Sahte robot: yön açısı, şarj olayı, saat eşlemesi
- **Durum:** Bitti
- **Öncelik:** P0
- **Şartname:** Ö4-1, G3 (Ö3-3 ölçümü)
- **Hikâye:** Geliştirici ve tester olarak sahte robotun yön açısı, anında şarj olayı ve saat eşlemesi verisi göndermesini istiyorum, böylece kriterler v2'yi robot olmadan test edebilelim.
- **Kabul kriterleri:**
  - [ ] Telemetride `yaw_deg`; yeni senaryo `turn` (90° dönüş) ve `drive` (ileri 1 m, dur).
  - [ ] `charging` değiştiği anda `event` (`charging_started` / `charging_stopped`) mesajı, doğru `t_ms` ile.
  - [ ] `pong` içinde `robot_t_ms`.
  - [ ] Mevcut 17 test ve yeni testler geçer.
- **Bağımlılık:** MD-2
- **Not:** Sena'nın 23.11.2026 kararlarından doğdu (kriterler v2).

### MD-17 Bağlantı ayarları ekranı ve protokol adaptörü
- **Durum:** Bitti
- **Öncelik:** P0
- **Şartname:** Ö4-1
- **Hikâye:** Test yapan kullanıcı olarak robotun bağlantı bilgilerini (adres, port, yol) uygulamanın ayarlarından girmek istiyorum, böylece uygulama robot ekibinin seçtiği uç noktaya, kodda değişiklik yapmadan bağlanabilsin.
- **Kabul kriterleri:**
  - [ ] Kodda varsayılan IP, port ya da yol yok; ilk açılışta adres boş, "Bağlan" pasif ve "Bağlantı ayarlarını gir" görünür.
  - [ ] Ayarlar ekranı: Adres, Port (1–65535), Yol (isteğe bağlı, boşsa `/`); hatalı alanlar Türkçe hata ile gösterilir, kaydedilmez.
  - [ ] Kaydedilen uç nokta S1'de görünür, cihazda saklanır, sonraki açılışta yüklenir; geçersiz eski kayıt yok sayılır.
  - [ ] Bağlıyken ayarlar değiştirilemez.
  - [ ] Mesaj biçimi tek adaptörde (`RobotProtocol`): uygulamanın geri kalanı biçimden bağımsız; adaptör yalnız ping kodlayabilir.
- **Bağımlılık:** MD-3
- **Not:** Sena'nın 30.11.2026 kararından doğdu (ADR-008).

### MD-18 Robot bağlantısı Bluetooth LE
- **Durum:** İncelemede
- **Öncelik:** P0
- **Şartname:** Ö4-1 (kablosuz iletişim, 1 Hz, şarj ve eğim canlı)
- **Hikâye:** Test yapan kullanıcı olarak robotu telefonda Bluetooth ile bulup bağlanmak istiyorum. Böylece ESP32'nin gönderdiği şarj, eğim, pil ve eldiven bilgileri canlı görünsün.
- **Kabul kriterleri:**
  - [ ] Wi-Fi bağlantısı uygulamadan kalktı. Bağlantı ayarlarında **Robotu tara** robotun servisini (`3c4a0001-…`) yayınlayan cihazları listeler. Listede servisi yayınlamayan cihazlar için "Tüm Bluetooth cihazlarını göster" seçeneği vardır. Seçilen cihaz saklanır; varsayılan cihaz yoktur.
  - [ ] Bluetooth kapalıysa ya da izin verilmediyse Türkçe bir uyarı görünür.
  - [ ] Bağlanınca 8 karakteristik (`3c4a0002`–`0009`) bir kez okunur (READ) ve bildirimlerine abone olunur (NOTIFY). Değerler UTF-8 metindir ve her biri kendi alanını günceller.
  - [ ] `NA` gelen alan "Ölçülmüyor" gösterilir; 0 ya da %0 gösterilmez. Değerlendirmede ölçülmemiş kabul edilir.
  - [ ] Eldiven komutu ("Sağa dön komutu alındı") ve eldiven–robot bağlantısı (LINK_LOST vb.) ayrı gösterilir. Telefonun bağlantısıyla karıştırılmaz.
  - [ ] 2 s'den uzun güncellenmeyen değer güncel gösterilmez. Telefon bağlantısı koparsa değerler "son bilinen" olarak gösterilir.
  - [ ] 1 Hz: Açılıştan beri geçen ms değerinin (`3c4a0008`) her güncellemesi bir telemetri sayılır. Ölçülen sıklık canlı panelde ve raporda görünür.
  - [ ] Şarj değeri 0→1 olunca şarj başlangıcı o anda kaydedilir (G3).
  - [ ] Sahte robot aynı GATT düzenini BLE ile taklit eder (`--na` ile bugünkü yazılım gibi).
  - [ ] Demo modu Bluetooth olmadan çalışmaya devam eder.
- **Bağımlılık:** MD-17
- **Not:** Bu madde Sena'nın 18.12.2026 kararından doğdu: BLE ile, yalnız Bluetooth kullanılacak. GATT düzeni robot ekibinden alındı (ADR-016). Açık sorular `docs/ekip-talepleri.md`'de.

### MD-19 Robot küp: dört yüzde işaretçi
- **Durum:** İncelemede
- **Öncelik:** P0
- **Şartname:** Ö4-2 (hareket ve yön kameradan)
- **Hikâye:** Test yapan kullanıcı olarak, robot arkasını ya da yanını kameraya döndüğünde de konumunun ve yönünün ölçülmesini istiyorum.
- **Kabul kriterleri:**
  - [ ] Robotun dört yüzünde ID 0 (ön), 3 (sağ), 4 (arka), 5 (sol) işaretçiler tanınır. Hangisi görünürse görünsün aynı robot konumu ve yönü hesaplanır.
  - [ ] Robot yerinde 360° döndüğünde yön kesintisiz değişir; yüz değişimlerinde 5°'den büyük sıçrama olmaz. Sola dönüş "sola", sağa dönüş "sağa" görünür.
  - [ ] Yalnız ön yüz görünürken sonuçlar MD-8 ile aynıdır.
  - [ ] Yazdırma dosyasında 6 işaretçi gerçek boyutta bulunur.
  - [ ] Simülatör robotu küp olarak çizer.
- **Not:** Sena'nın 21.12.2026 kararı (ADR-018). Yarım genişlik M6 ile mekanik ekipten bekleniyor.
