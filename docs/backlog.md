# Backlog

Sahibi: PO rolü. Format ve kurallar: `.claude/skills/po/SKILL.md`.
Öncelik: **P0** puan için zorunlu · **P1** güvenilirlik/kullanılabilirlik · **P2** ekstra.

## Özet

| ID | Başlık | Öncelik | Şartname | Durum |
|---|---|---|---|---|
| MD-1 | Proje iskeleti ve şartname yapılandırması | P0 | – | Bitti |
| MD-2 | Sahte robot sunucusu | P0 | Ö4-1 | Bitti |
| MD-3 | Robota bağlanma ve bağlantı takibi | P0 | Ö4-1, 5.2 | Tasarlandı |
| MD-4 | Canlı şarj ve eğim paneli | P0 | Ö4-1 | Tasarlandı |
| MD-5 | Görev seçimi ve test akışı (Başlat/Bitir, sayaç) | P0 | 5.2 | Tasarlandı |
| MD-6 | Kamera kaydı ve kare akışı | P0 | Ö4-2, Ö4-4 | Tasarlandı |
| MD-7 | Kalibrasyon: alan ve ölçek ayarı | P0 | Ö4-2 | Tasarlandı |
| MD-8 | ArUco ile konum, mesafe ve yön takibi | P0 | Ö4-2 | Tasarlandı |
| MD-9 | Canlı hareket ve yön sınıflandırması | P0 | Ö4-2 | Tasarlandı |
| MD-10 | Görev değerlendirme motoru (geçti/kaldı) | P0 | Ö4-3 | Tasarlandı |
| MD-11 | Değiştirilemez test kaydı ve rapor | P0 | Ö4-4, Ö5 | Tasarlandı |
| MD-12 | Geçmiş testler ve dışa aktarma | P1 | Ö4-4 | Tasarlandı |
| MD-13 | Otomatik bitiş koşulu tespiti | P1 | 5.2 | Tasarlandı |
| MD-14 | Final provası modu (4 tekrar) | P1 | Ö5 | Tasarlandı |
| MD-15 | Test cihazına kurulum (APK / TestFlight) | P1 | – | Onaylı |

**Önerilen sıra:** MD-1 → MD-2 → MD-3 → MD-4 → MD-5 → MD-6 → MD-7 → MD-8 → MD-9 → MD-10 → MD-11, ardından P1'ler.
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
  - [ ] `docs/protocol.md` v0.1'e uygun `hello` ve 1 Hz `telemetry` gönderir, `ping`'e `pong` döner.
  - [ ] Senaryolar komut satırından seçilebilir: normal, 3 s kopma, bozuk JSON, şarj başlangıcı, yüksek eğim/düşme.
  - [ ] Bilgisayarda tek komutla çalışır; telefon aynı ağdan bağlanabilir.
- **Bağımlılık:** –

### MD-3 Robota bağlanma ve bağlantı takibi
- **Durum:** Tasarlandı
- **Öncelik:** P0
- **Şartname:** Ö4-1, 5.2 (bağlantı doğrulama, 2 s kopmama)
- **Hikâye:** Test yapan kullanıcı olarak robota Wi-Fi üzerinden bağlanıp bağlantının sağlıklı olduğunu görmek istiyorum, böylece teste güvenle başlayabileyim.
- **Kabul kriterleri:**
  - [ ] Robot adresi girilebilir ve hatırlanır (varsayılan `192.168.4.1:8765`).
  - [ ] Bağlantı durumu ekranda: Bağlı / Zayıf (>1,5 s veri yok) / Koptu (>2 s).
  - [ ] Kopmada otomatik yeniden bağlanma; mock'un 3 s kopma senaryosunda 2 s içinde "Koptu" görünür, sunucu dönünce kendiliğinden "Bağlı" olur.
  - [ ] Gelen mesaj sıklığı (Hz) ve kayıp `seq` sayısı görünür.
  - [ ] Uygulamada robota hareket komutu gönderen bir kontrol yoktur.
- **Bağımlılık:** MD-1, MD-2. Gerçek robot için elektronik ekibinin protokolü uygulaması.

### MD-4 Canlı şarj ve eğim paneli
- **Durum:** Tasarlandı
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
- **Durum:** Tasarlandı
- **Öncelik:** P0
- **Şartname:** 5.2 (görev seçimi, Başlat/Bitir, sayaç)
- **Hikâye:** Test yapan kullanıcı olarak dört görevden birini seçip "Testi Başlat" ve "Testi Bitir" ile testi yönetmek istiyorum, böylece her görev şartnamedeki akışla kaydedilsin.
- **Kabul kriterleri:**
  - [ ] Görev listesi: Statik Denge, Robot Yönlendirmesi, Şarj Etme, Bütünleşik Görev; her birinin başarı metriği seçim ekranında yazılı.
  - [ ] Robot bağlı değilse "Testi Başlat" pasif ve nedeni yazılı.
  - [ ] "Testi Başlat" anında başlangıç zaman damgası alınır ve kamera kaydı başlar.
  - [ ] Test sırasında geçen süre sayacı (0,1 s çözünürlük), canlı şarj/eğim ve kamera önizlemesi görünür.
  - [ ] "Testi Bitir" yanlışlıkla basılmaya karşı korumalı (basılı tut veya onay).
- **Bağımlılık:** MD-3, MD-4, MD-6

### MD-6 Kamera kaydı ve kare akışı
- **Durum:** Tasarlandı
- **Öncelik:** P0
- **Şartname:** Ö4-2, Ö4-4 (video kaydı)
- **Hikâye:** Test yapan kullanıcı olarak test boyunca videonun kaydedilmesini ve aynı anda görüntünün analiz edilmesini istiyorum, böylece hem kanıt hem ölçüm elde edileyim.
- **Kabul kriterleri:**
  - [ ] Kamera izni istenir; reddedilirse açıklama ve ayarlara yönlendirme gösterilir.
  - [ ] Test boyunca video kaydı (en az 720p) ve eşzamanlı olarak analiz için ≥15 fps kare akışı.
  - [ ] Her video karesi test başlangıcına göre zaman damgasıyla eşlenebilir.
  - [ ] 3 dakikalık test kesintisiz kaydedilir; depolama yetersizse test başlamadan uyarılır.
- **Bağımlılık:** MD-1
- **Notlar:** Teknik risk: Flutter'da kayıt ve kare akışının aynı anda çalışması platforma göre farklılık gösterebilir; Developer ilk iş bunu doğrular.

### MD-7 Kalibrasyon: alan ve ölçek ayarı
- **Durum:** Tasarlandı
- **Öncelik:** P0
- **Şartname:** Ö4-2 (mesafe ölçümü için ön koşul)
- **Hikâye:** Test yapan kullanıcı olarak telefonu yerleştirdikten sonra hızlı bir kalibrasyon yapmak istiyorum, böylece mesafe ölçümleri doğru olsun.
- **Kabul kriterleri:**
  - [ ] Kalibrasyon ekranı robotun işaretçisini kamerada bulur ve "hazır" der.
  - [ ] İşaretçi kenar uzunluğu ayarlanabilir (varsayılan 10 cm).
  - [ ] Bilinen 1,00 m'lik bir hareketle doğrulama adımı: ölçülen değer ekranda gösterilir.
  - [ ] Kalibrasyon yapılmadan test başlatılırsa uyarı verilir.
  - [ ] Şarj istasyonu üzerindeki ikinci işaretçi bulunur ve istasyon konumu kaydedilir (G3, G4 için; `docs/task-criteria.md`).
- **Bağımlılık:** MD-6, MD-8

### MD-8 ArUco ile konum, mesafe ve yön takibi
- **Durum:** Tasarlandı
- **Öncelik:** P0
- **Şartname:** Ö4-2
- **Hikâye:** Değerlendirici olarak robotun konumunun ve kat ettiği mesafenin kameradan ölçülmesini istiyorum, böylece 0,8–1,2 m şartı otomatik doğrulansın.
- **Kabul kriterleri:**
  - [ ] Her analiz karesinde işaretçinin konumu (m) ve yönelimi (derece) hesaplanır.
  - [ ] Örnek test videolarında 1,0 m'lik harekette ölçüm hatası ≤ ±5 cm.
  - [ ] İşaretçi kısa süre (<1 s) kaybolursa takip sürer; uzun kayıp ekranda uyarı olarak görünür ve kayda yazılır.
  - [ ] Ölçümler zaman damgasıyla test kaydına yazılır.
- **Bağımlılık:** MD-6. Mekanik ekipten işaretçinin robot üzerindeki yeri.

### MD-9 Canlı hareket ve yön sınıflandırması
- **Durum:** Tasarlandı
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
- **Durum:** Tasarlandı
- **Öncelik:** P0
- **Şartname:** Ö4-3, 5.2 (otomatik geçti/kaldı)
- **Hikâye:** Değerlendirici olarak test bittiğinde seçilen görevin otomatik geçti/kaldı kararını gerekçesiyle görmek istiyorum, böylece karar tarafsız olsun.
- **Kabul kriterleri:**
  - [ ] Dört görevin değerlendirmesi `docs/task-criteria.md`'deki ölçüm, kaynak ve eşiklerle **birebir** uygulanır (G1 Statik Denge, G2 Robot Yönlendirmesi, G3 Şarj Etme, G4 Bütünleşik Görev) ve ortak kurallar (O1–O6) her görevde kontrol edilir.
  - [ ] Her kriter için rapora şu yazılır: ölçülen değer, eşik, kaynak (kamera / telemetri / saat / kullanıcı beyanı), etiket ([Ş] / [U] / [B]), sonuç (✓ / ✕ / bilgi).
  - [ ] Karar yalnızca [Ş] ve [U] kriterlerinden çıkar; [B] değerleri kararı etkilemez.
  - [ ] G4'te adımlar sırayla değerlendirilir; her adımın zamanı rapora yazılır.
  - [ ] Yük durumu: "Testi Bitir"den sonra, karar verilmeden önce kullanıcı "Kutu robotta / Kutu düştü" seçer. Seçim zorunludur, raporda **"kullanıcı beyanı"** olarak etiketlenir ve kayıt mühürlendikten sonra değiştirilemez. "Kutu düştü" seçilirse karar Kaldı olur.
  - [ ] Her eşik `spec_config.dart`'ta; [U] eşikleri tek yerden değiştirilebilir.
  - [ ] Her görev için geçti/kaldı sınır değerlerini kapsayan birim testleri (ör. G2: 0,79 / 0,80 / 1,20 / 1,21 m; G3: Δ = 5,0 / 5,1 s; G1: 29,9 / 30,0 s).
- **Bağımlılık:** MD-4, MD-8, MD-9
- **Karar (Sena, 23.11.2026):** Taşınan eşyanın durumu test sonunda kullanıcı tarafından işaretlenir.

### MD-11 Değiştirilemez test kaydı ve rapor
- **Durum:** Tasarlandı
- **Öncelik:** P0
- **Şartname:** Ö4-4, Ö5
- **Hikâye:** Değerlendirici olarak her testin video, ölçümler ve kararla birlikte sonradan değiştirilemeyecek şekilde saklanmasını istiyorum, böylece sonuçlara güvenebileyim.
- **Kabul kriterleri:**
  - [ ] Test bitince otomatik rapor: görev, tarih-saat, süre, ölçümler, karar, video, telemetri günlüğü, bağlantı kopmaları.
  - [ ] Kayıt ve video SHA-256 özetiyle mühürlenir, kayıtlar zincirlenir (ADR-004).
  - [ ] Uygulamada sonucu düzenleme yolu yoktur; dosya dışarıdan değiştirilirse rapor "Bütünlük bozuk" gösterir.
  - [ ] Arka arkaya 4 test sorunsuz kaydedilir.
- **Bağımlılık:** MD-5, MD-6, MD-10

### MD-12 Geçmiş testler ve dışa aktarma
- **Durum:** Tasarlandı
- **Öncelik:** P1
- **Şartname:** Ö4-4 (dolaylı)
- **Hikâye:** Ekip üyesi olarak geçmiş testleri listeleyip raporu PDF ve JSON olarak paylaşmak istiyorum, böylece proje raporunda kullanabileyim.
- **Kabul kriterleri:**
  - [ ] Tarih, görev ve karara göre liste ve filtre.
  - [ ] Rapor PDF + JSON + video olarak paylaşılabilir.
- **Bağımlılık:** MD-11

### MD-13 Otomatik bitiş koşulu tespiti
- **Durum:** Tasarlandı
- **Öncelik:** P1
- **Şartname:** 5.2 ("bitiş koşulunu otomatik tespit")
- **Hikâye:** Test yapan kullanıcı olarak görev tamamlanınca testin kendiliğinden bitmesini istiyorum, böylece süre ölçümü elle basmaya bağlı kalmasın.
- **Kabul kriterleri:**
  - [ ] Her görev için bitiş koşulu tanımlı (ör. Statik Denge'de 30 s dolunca; Şarj'da `charging=true` olunca; Yönlendirme'de robot 3 s durunca).
  - [ ] Elle "Testi Bitir" her zaman mümkün.
- **Bağımlılık:** MD-10

### MD-14 Final provası modu
- **Durum:** Tasarlandı
- **Öncelik:** P1
- **Şartname:** Ö5 (4 bağımsız tekrar)
- **Hikâye:** Ekip olarak bütünleşik görevi 4 kez arka arkaya kaydedip özetini görmek istiyorum, böylece final gününe hazır olalım.
- **Kabul kriterleri:**
  - [ ] "Prova" oturumu 4 testi gruplar, sonunda 4/4 özet gösterir.
- **Bağımlılık:** MD-11

### MD-15 Test cihazına kurulum
- **Durum:** Onaylı
- **Öncelik:** P1
- **Şartname:** –
- **Hikâye:** Ekip üyesi olarak uygulamayı kendi telefonuma kolayca kurmak istiyorum, böylece her sürümü deneyebileyim.
- **Kabul kriterleri:**
  - [ ] Her `main` güncellemesinde Android APK GitHub Actions ile üretilir ve indirilebilir.
  - [ ] iOS için kurulum yolu belgelenir (Mac ile yerel kurulum veya TestFlight).
  - [ ] Uygulama adı "CDTP Değerlendirme" (Android etiketi, iOS görünen ad) — MD-1 incelemesi Ö6.
  - [ ] Final öncesi Flutter sürümü CI'da sabitlenir ve `pubspec.yaml` SDK alt sınırı gerçek sürüme çekilir (şartname 4.1 dondurma) — MD-1 incelemesi Ö4.
- **Bağımlılık:** MD-1
