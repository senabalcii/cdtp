# Görev Değerlendirme Kriterleri (v2.4)

Sahibi: PO. Durum: **v2.4, 24.11.2026.** Beş bağımsız incelemenin bulguları (`docs/reviews/task-criteria-and-design.md`: Z1–Z9, Y1–Y8, N1–N3, R1–R5, K1–K3, V1–V3) ve Sena'nın kararları işlendi.

Her görev için uygulamanın **neyi, hangi kaynaktan, hangi eşikle** ölçtüğü ve **geçti** kararını nasıl verdiği.
Tüm sayılar `app/lib/core/spec_config.dart` içinde tutulur ve bu belgeyle birebir aynı olmalıdır.

## İlke
**Uygulama, jürinin "Geçti" diyeceği bir denemeye "Kaldı" dememelidir** (Sena kararı, 23.11.2026). Karar yalnız şartnamedeki kriterlerle ve bunları ölçmek için zorunlu tanımlarla verilir. Şartnameden sıkı olan ya da yalnız önerilen görevden (5.3) gelen her ölçü **bilgi** olarak raporlanır.

**Etiketler**
- **[Ş] Şartname:** Şartnameden gelen kriter. Kararı belirler.
- **[U] Ölçüm tanımı:** Şartnamedeki bir kavramı ölçülebilir yapmak için gereken tanım ya da eşik. Kararı belirler, denemelerden sonra Sena onayıyla ayarlanır.
- **[B] Bilgi:** Raporda görünür, kararı **etkilemez**.
- Kriter sonucu: ✓ sağlandı · ✕ sağlanmadı · **ölçülemedi** (karar: Kaldı, rapor nedenini yazar) · bilgi.

---

## Ortak tanımlar [U]

| Ad | Tanım | Değer |
|---|---|---|
| T0 Konum filtresi | Tüm kamera konumları önce 0,2 s'lik **medyan filtreden** (tek sayıda kare; 15 fps'te 3 kare) geçirilir; 0,3 s'den kısa sıçramalar yok sayılır (tek karelik gürültü varışı ya da hareketsizliği değiştirmez) | 0,2 s · 0,3 s |
| T1 Hareketsiz | Bir t anında, **t'de biten** 1,0 s'lik pencerede robot işaretçisinin (kamera, T0 sonrası) konum aralığı ≤ 0,03 m. Hareketsiz aralığın **başlangıcı**, bu koşulu sağlayan ilk pencerenin başıdır. Yalnız kamera kullanılır (≥ 15 fps); telemetri gerekmez | 1,0 s · 0,03 m |
| T2 Hareket başladı | Robot, test başlangıç konumundan ilk kez ≥ 0,10 m uzaklaştığı an | 0,10 m |
| T3 Mesafe | Başlangıç konumu ile son konum arasındaki **düz (Öklid) uzaklık**, zemin düzleminde | – |
| T4 Yön | Yer değiştirme vektörünün, robotun test başındaki ileri yönü üzerindeki izdüşümünün işareti: + = İleri, − = Geri. Başlangıç ileri yönü robot işaretçisinin pozundan (M5), yedek olarak `yaw_deg`'den | – |
| T5 Yön açısı | Robottan gelen yön açısı verisi (Sena kararı; uygulamada `TelemetryMessage.yawDeg`). Yalnız **dönüş miktarı** için kullanılır ([B] ölçüler) | – |
| T6 İstasyon noktası | Kalibrasyonda robot **istasyona yerleşmiş haldeyken** kaydedilen robot işaretçisi konumu. İstasyon işaretçisi (ID 1) yalnız istasyonun ya da kameranın kaymadığını doğrular | – |
| T7 İstasyona varış | Önce robotun **son durma konumu** P_son belirlenir: görev bitişinden önceki son hareketsiz (T1) 1 s penceresinin **medyan** konumu. Bitişte robot hareketsiz değilse P_son = son 1 s'nin medyanı ve raporda "robot durmadı" notu. Varış = robotun P_son'a ≤ **0,01 m** (varış yarıçapı, T1'den ayrı) mesafeye **son kez** girdiği an. Küçük yarıçap, son santimleri yavaş yanaşan robotta varışı erkene çekmez; gürültü varışı yalnız geciktirir (jüri lehine). Yavaş hizalanma ve yaklaşırken verilen molalar böylece varışı erkene çekmez. Robot istasyonda sayılır: P_son, İstasyon noktasına ≤ 0,20 m | 0,01 m · 0,20 m |
| T8 Şarj başlangıç anı | Robotun bildirdiği şarj başlangıcının robot saatindeki anı, telefon saatine çevrilmiş hali (saat eşlemesi). Uygulamada `RobotEventMessage` (`charging_started`). **Yedek:** olay gelmezse, telemetride `charging` false → true geçişi; an, iki örnek arasının **başı** alınır (robot lehine) ve raporda "yaklaşık" işaretlenir | – |
| T9 Kutu düştü | Kutu işaretçisinin (ID 2) robot işaretçisine uzaklığı test başındakinden **> 0,20 m** farklı (kutu robottan ayrıldı). 0,10–0,20 m kayma yalnız uyarı [B]. Kamera ayrılmayı gördüyse sonuç kesindir; kullanıcı onayı istenmez ve kamera kanıtı kullanıcı beyanından önce gelir | 0,20 m |
| T10 Robot düştü | Telemetri: \|eğim\| ≥ 45° **ya da** robotun bildirdiği düşme durumu. Telemetri o anda kopuksa yedek: robot işaretçisinin kamerada ≥ 0,15 m aşağı inmesi | 45° · 0,15 m |
| T11 Bağlantı kopması | Ardışık iki telemetri mesajı arasında **> 2,00 s** boşluk (telefon saatiyle, mesajın alındığı an) | 2,00 s |
| T12 İşaretçi kaybı | Robot işaretçisinin kamerada **> 1,0 s** görünmemesi | 1,0 s |

---

## Ortak kurallar (her görevde)

| # | Kural | Kaynak | Karar |
|---|---|---|---|
| O1 | Robot düşmedi (T10), **görevin ölçüm aralığı içinde** | Telemetri, yedek kamera | **[Ş]** (şartname 7) |
| O2 | İlaç kutusu robotta kaldı (T9) | Kamera, kutu işaretçisi | **[Ş]** (şartname 7; 5.2 metrik). Sena kararı: otomatik |
| O3 | Kayıt üretildi ve mühürlendi (video + JSON + SHA-256) | Uygulama | **[Ş]** (Ö4-4) |
| O4 | Ölçülebilirlik: bir [Ş]/[U] kriterinin dayandığı aralıkta bağlantı kopması (T11) ya da işaretçi kaybı (T12) olduysa ve kriter başka kaynaktan belirlenemiyorsa o kriter **ölçülemedi** | – | **[U]** |
| O5 | Bağlantı kopmaları, telemetri sıklığı | Telemetri | **[B]** (Ö4-1 uygulama gereksinimi, MD-3'te test edilir) |
| O6 | Süre doğruluğu (jüri kronometresine göre ±2 s) | – | **Karar dışı.** Uygulama kalite gereksinimi (5.2), manuel testle doğrulanır |

**Kutu belirsizse:** Kutu işaretçisi 2 s'den uzun görünmezse O2 "belirsiz" olur. Test sonunda kullanıcı onayı istenir (S5); cevap raporda **kullanıcı beyanı** olarak ayrıca işaretlenir.

---

## G1 Statik Denge (Modül A · Ö1-1)
**Amaç:** Robot 30 s dengede kalır.
**Ön koşul:** Kalibrasyon gerekmez (karar kamera ölçeğine dayanmaz).
**Ölçüm aralığı:** 0 – 30,0 s. **Kayıt** 32 s'de otomatik biter (jüri kronometresiyle ±2 s farkı kapsamak için); 30,0–32 s arası yalnız bilgi.

| Ölçüm | Kaynak | Eşik |
|---|---|---|
| 0–30,0 s arasında düşme yok (O1 bu aralıkta) | Telemetri, yedek kamera | **düşmedi [Ş]** |
| Başlangıçtan en büyük uzaklaşma | Kamera | [B] |
| En büyük \|eğim\|, eğim sapması, 30–32 s arası durum | Telemetri | [B] |

**Geçti:** 0–30,0 s arasında düşme yok, O2, O3.

## G2 Robot Yönlendirmesi (Modül B · Ö1-2, Ö1-3)
**Amaç:** Robot seçilen yönde (İleri ya da Geri, S2'de seçilir) yaklaşık 1 m gider ve durur.
**Ön koşul:** Kalibrasyon.
**Otomatik bitiş:** hareket başladıktan (T2) sonra mesafe (T3) **≥ 0,80 m** iken robot ≥ 3,0 s hareketsiz (T1). Ara duraklar (eldiven komutları arası, ~0,5 m) testi bitirmez. Ayrıca "Testi Bitir" ya da 60 s zaman aşımı [U] (sonuç Kaldı, neden "zaman aşımı").

| Ölçüm | Kaynak | Eşik |
|---|---|---|
| Hareket yönü (T4) | Kamera | **= beklenen yön [Ş]** |
| Mesafe (T3), bitişteki son konum | Kamera | **0,80 – 1,20 m [Ş]** |
| Son konumda durma | Kamera (T1) | **≥ 3,0 s [Ş]** (Ö1: "1 m gidip 3 s durma") |
| Yanal sapma, dönüş miktarı (T5), ara duraklar, süre, ortalama hız | Kamera + telemetri + saat | [B] |

**Geçti:** yön doğru, mesafe 0,80–1,20 m, son konumda ≥ 3 s durma, O1–O3.
**Not:** Ö1-3 "1 m geri dönüp" iki türlü okunabilir; uygulama **geri geri gitme** olarak yorumlar. Danışmana soruldu (`ekip-talepleri.md` D3).

## G3 Şarj Etme (Modül C · Ö3-3)
**Amaç:** Robot istasyona yerleştikten sonra şarj en geç 5 s içinde kendiliğinden başlar.
**Ön koşul:** Kalibrasyon, İstasyon noktası kayıtlı (T6).
**Otomatik bitiş:** şarj başlangıcından (T8) sonra robotun istasyonda (İstasyon noktasına ≤ 0,20 m) hareketsiz (T1) olduğu **ilk an**; robot şarj anında zaten hareketsizse bitiş t_şarj'dır. Bu koşul sağlanmasa da test **en geç t_şarj + 5 s**'de biter ve P_son T7'ye göre belirlenir. Ayrıca "Testi Bitir". Canlı otomatik bitiş, değerlendirmede kullanılan filtrelenmiş (T0) konumlarla aynı veriyle hesaplanır.
**Zaman aşımı (60 s) [U] şarj başlangıcına uygulanır:** t_şarj ≤ 60 s ise test, P_son belirlenene kadar (en çok +5 s) sürer; 60 s'de şarj yoksa Kaldı. Zaman aşımında da tüm kriter satırları doldurulur; neden önceliği: robot istasyonda değil (P_son > 0,20 m) → şarj başlamadı → zaman aşımı.

| Ölçüm | Kaynak | Eşik |
|---|---|---|
| Robot istasyonda: P_son İstasyon noktasına ≤ 0,20 m | Kamera | **evet [U]** |
| Varış anı t_varış (T7: P_son'a ≤ 0,03 m son giriş) | Kamera | tespit edildi |
| Şarj başlangıç anı t_şarj (T8) | Robot olayı (yedek: telemetri) | tespit edildi |
| Şarj gecikmesi Δ = t_şarj − t_varış | Hesap | **Δ ≤ 5,0 s [Ş]** |
| Şarj başladığında robot İstasyon noktasına ≤ 0,20 m | Kamera | **evet [U]** (şarjın istasyonda başladığını doğrular; tek yarıçap 0,20 m) |
| Yerleşmede eğim, yaklaşma süresi, pil başta/sonda | Telemetri + saat | [B] |

**Geçti:** robot istasyonda, Δ ≤ 5,0 s, şarj başladığında robot istasyona ≤ 0,20 m, O1–O3.
**Δ negatifse** (şarj, robot tam durmadan, temas anında başladıysa): robot şarj anında istasyona ≤ 0,20 m ise **Geçti**; rapor Δ'yı olduğu gibi gösterir.

## G4 Bütünleşik Görev (Modül E · Ö5)
**Amaç:** Puanlanan bütünleşik görevin (Ö5) adımları tamamlanır: hedefe git → kutuyu düşürmeden 5 s bekle → istasyona yerleş → şarj başlar.
**Ön koşul:** Kalibrasyon, İstasyon noktası kayıtlı. Hedef nokta istasyona > 0,20 m uzakta olmalı (operatöre S2b'de hatırlatılır).
**Otomatik bitiş:** A5 tamamlanınca (G3 bitiş kuralı). Ayrıca "Testi Bitir". Zaman aşımı (300 s) [U] G3'teki gibi şarj başlangıcına uygulanır.

| Adım | Ölçüm | Kaynak | Eşik |
|---|---|---|---|
| A1 Başlangıç dengesi | Hareketsiz denge süresi | Kamera | [B] (yalnız 5.3'te) |
| A2 Taşıma mesafesi | Başlangıçtan en uzak noktaya uzaklık | Kamera | [B] (yalnız 5.3'te) |
| A3 Yön değiştirme | Yön açısında (T5) en büyük değişim | Telemetri | [B] (yalnız 5.3'te) |
| A4 Hedefte bekleme | Hareket başladıktan (T2) **sonra** ve istasyona varıştan (T7) **önce**, robot İstasyon noktasına **> 0,20 m** uzaktayken herhangi bir hareketsiz aralık; aralık boyunca kutu robotta. İstasyon bölgesindeki bekleme sayılmaz | Kamera (T1, T9) | **≥ 5,0 s [Ş]** (Ö5: "kutuyu düşürmeden 5 s bekler") |
| A5 Şarj | G3 kuralı (varış + Δ ≤ 5 s + istasyonda) | Kamera + robot olayı | **[Ş]** |
| — | Adım zamanları, toplam süre ve yol | Saat + kamera | [B] |

**Geçti:** T2 → A4 → A5 sırası sağlandı, O1–O3.

---

## Zaman aşımları ve kayıt süresi [U]
| Görev | Otomatik bitiş | Zaman aşımı |
|---|---|---|
| G1 | 32 s (ölçüm 0–30 s) | – |
| G2 | Mesafe ≥ 0,80 m iken 3 s hareketsiz | 60 s |
| G3 | Şarj sonrası istasyonda hareketsiz olunan ilk an | 60 s (şarj başlangıcına) |
| G4 | A5 (G3 kuralı) | 300 s (şarj başlangıcına) |

Zaman aşımında sonuç **Kaldı**, neden "zaman aşımı". Video kaydı en az 6 dakikayı (G4: 300 s zaman aşımı + en çok 5 s bitiş + pay) kesintisiz desteklemelidir.

## Diğer ekiplerden gerekenler
Ayrıntı: `docs/ekip-talepleri.md`. Mekanik ekip: robot (ID 0), istasyon (ID 1) ve kutu (ID 2) işaretçileri, robot işaretçisinin yönü. Robottan gelen verilerin (yön açısı, şarj başlangıç anı) biçimi robot ekibinindir; uygulama bunları adaptörde karşılar (ADR-008).

## Kararlar
| Tarih | Karar | Kaynak |
|---|---|---|
| 23.11.2026 | Kutu durumu kutu işaretçisiyle otomatik; beyan yalnız belirsizlikte | Sena |
| 23.11.2026 | Yön açısı robottan gelen veriden | Sena |
| 23.11.2026 | Şarj başlangıcı robotun anında gönderdiği olayla | Sena |
| 23.11.2026 | Şartnameden sıkı eşikler yalnız bilgi; "jüri Geçti derken Kaldı deme" ilkesi | Sena |
| 23.11.2026 | G4: puanlanan Ö5 sırası esas; 5.3'ten gelen A1, A2, A3 bilgi (ilkeye göre) | PO |
| 23.11.2026 | Hareketsizlik yalnız kameradan; G2 otomatik bitişi ≥ 0,80 m'de; kutu düşmesi > 0,20 m ayrılma; G1 düşme kontrolü 0–30 s | PO (inceleme Y2–Y7) |
| 23.11.2026 | Varış = son durma konumuna ≤ 3 cm son giriş; istasyon için tek yarıçap 0,20 m; kutu ayrılmasını kamera gördüyse kamera kanıtı beyandan önce gelir | PO (inceleme N1, W2) |
| 24.11.2026 | Konum medyan filtresi; P_son = son hareketsiz pencerenin medyanı; A4 istasyon bölgesi dışında; G3/G4 zaman aşımı şarj başlangıcına; ara değerler S4'te "geçici" | PO (inceleme R1–R5) |
| 24.11.2026 | Varış yarıçapı 0,01 m (T1'den ayrı); G3 bitişi en geç t_şarj + 5 s; istasyon bölgesindeki bekleme S6'da "sayılmadı" bilgisi; G4 hedefi istasyona > 0,20 m | PO (inceleme N3, V1–V3) |
