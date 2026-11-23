# Görev Değerlendirme Kriterleri (v2)

Sahibi: PO. Durum: **v2 – bağımsız inceleme bulguları (`docs/reviews/task-criteria-and-design.md`) ve Sena kararlarıyla güncellendi, 23.11.2026.**

Her görev için uygulamanın **neyi, hangi kaynaktan, hangi eşikle** ölçtüğü ve **geçti** kararını nasıl verdiği.
Tüm sayılar `app/lib/core/spec_config.dart` içinde tutulur ve bu belgeyle birebir aynı olmalıdır.

## İlke
**Uygulama, jürinin "Geçti" diyeceği bir denemeye "Kaldı" dememelidir.** Bu yüzden karar yalnız şartnamedeki kriterlerle ve bunları ölçmek için zorunlu olan tanımlarla verilir. Şartnameden sıkı olan her ek ölçü yalnız bilgi olarak raporlanır (Sena kararı, 23.11.2026).

**Etiketler**
- **[Ş] Şartname:** Şartnameden gelen kriter. Kararı belirler.
- **[U] Uygulama tanımı:** Şartnamedeki bir kavramı ölçülebilir yapmak için gereken tanım ya da eşik (ör. "hareketsiz" ne demek). Kararı belirler, denemelerden sonra Sena onayıyla ayarlanır.
- **[B] Bilgi:** Raporda görünür, kararı **etkilemez**.

---

## Ortak tanımlar [U]
Bu tanımlar tüm görevlerde aynıdır.

| Ad | Tanım | Değer |
|---|---|---|
| T1 Hareketsiz | Son 1,0 s içinde robot işaretçisinin konum aralığı ≤ 0,03 m **ve** robot yön açısı (`yaw_deg`) aralığı ≤ 5° | 1,0 s · 0,03 m · 5° |
| T2 Hareket başladı | Robot, test başlangıç konumundan ≥ 0,05 m uzaklaştı | 0,05 m |
| T3 Mesafe | Başlangıç konumu ile son konum arasındaki **düz (Öklid) uzaklık**, zemin düzleminde | – |
| T4 Yön | Yer değiştirme vektörünün, robotun test başındaki ileri yönü üzerindeki izdüşümünün işareti: + = İleri, − = Geri | – |
| T5 Yön açısı | Robotun telemetride gönderdiği `yaw_deg` (Sena kararı; tek ArUco 45–90° dönüşte görünmez oluyor) | – |
| T6 İstasyon noktası | Kalibrasyonda robot **istasyona yerleşmiş haldeyken** kaydedilen robot işaretçisi konumu. İstasyon işaretçisi (ID 1) yalnız istasyonun/kameranın kaymadığını doğrulamak için kullanılır | – |
| T7 İstasyona varış | Robot işaretçisinin İstasyon noktasına uzaklığı ilk kez ≤ 0,10 m olduğu an | 0,10 m |
| T8 Şarj başlangıç anı | Robotun gönderdiği `charging_started` olayının robot saati (`t_ms`), telefon saatine çevrilmiş hali (saat eşlemesi: ping/pong, RTT/2) | – |
| T9 Kutu düştü | Kutu işaretçisinin (ID 2) robot işaretçisine göre konumu test başındakinden > 0,10 m farklı **ya da** kutu işaretçisi zemin seviyesinde görüldü | 0,10 m |
| T10 Düştü (robot) | \|eğim\| ≥ 45° **ya da** telemetri `state = fallen` | 45° |

---

## Ortak kurallar (her görevde)

| # | Kural | Kaynak | Karar |
|---|---|---|---|
| O1 | Robot düşmedi (T10) | Telemetri | **[Ş]** (şartname 7: dengenin bozulması alt testi başarısız yapar) |
| O2 | İlaç kutusu robotta kaldı (T9) | Kamera, kutu işaretçisi (Sena kararı: otomatik) | **[Ş]** (şartname 7: kutu düşerse alt test başarısız; 5.2 metrik) |
| O3 | Kayıt üretildi ve mühürlendi (video + JSON + SHA-256) | Uygulama | **[Ş]** (Ö4-4) |
| O4 | Bağlantı kopmaları | Telemetri | **[B]**. Kopma, görevin bir [Ş] kriterini ölçmeye yetecek veriyi engellediyse o kriter "**ölçülemedi**" olur ve karar **Kaldı** olur; rapor nedenini yazar |
| O5 | Telemetri sıklığı | Telemetri | **[B]** (Ö4-1 uygulama gereksinimi, MD-3'te test edilir) |
| O6 | Süre doğruluğu (jüri kronometresine göre ±2 s) | – | **Karar dışı.** Uygulama kalite gereksinimi (5.2), manuel testle doğrulanır |

**Kutu belirsizse:** Kutu işaretçisi 2 s'den uzun görünmezse O2 "belirsiz" olur. Test sonunda kullanıcıdan onay istenir; cevap raporda **kullanıcı beyanı** olarak ayrıca işaretlenir.

---

## G1 Statik Denge (Modül A · Ö1-1)
**Amaç:** Robot 30 s dengede kalır.
**Ön koşul:** Kalibrasyon gerekmez (karar kamera ölçeğine dayanmaz).
**Başlar:** "Testi Başlat". **Biter:** 32 s'de otomatik (jüri kronometresiyle ±2 s farkı kapsamak için), ya da düşmede, ya da "Testi Bitir".

| Ölçüm | Kaynak | Eşik |
|---|---|---|
| Düşmeden geçen süre (başlangıç → ilk düşme ya da bitiş) | Saat + telemetri | **≥ 30,0 s [Ş]** |
| Başlangıçtan en büyük uzaklaşma | Kamera | [B] |
| En büyük \|eğim\|, eğim standart sapması | Telemetri | [B] |

**Geçti:** süre ≥ 30,0 s ve O1–O3.

## G2 Robot Yönlendirmesi (Modül B · Ö1-2, Ö1-3)
**Amaç:** Robot seçilen yönde (İleri ya da Geri, S2'de seçilir) yaklaşık 1 m gider ve durur.
**Ön koşul:** Kalibrasyon.
**Başlar:** "Testi Başlat". **Biter:** hareket başladıktan (T2) sonra robot ≥ 3 s hareketsiz (T1) kalınca otomatik; ya da "Testi Bitir"; ya da 60 s zaman aşımı [U] → sonuç Kaldı, neden "zaman aşımı".

| Ölçüm | Kaynak | Eşik |
|---|---|---|
| Hareket yönü (T4) | Kamera + `yaw_deg` | **= beklenen yön [Ş]** |
| Mesafe (T3) | Kamera | **0,80 – 1,20 m [Ş]** |
| Son konumda durma | Kamera (T1) | **≥ 3,0 s [Ş]** (Ö1: "1 m gidip 3 s durma") |
| Yanal sapma | Kamera | [B] |
| Süre, ortalama hız | Saat + kamera | [B] |

**Geçti:** yön doğru, mesafe 0,80–1,20 m, ≥ 3 s durma ve O1–O3.

## G3 Şarj Etme (Modül C · Ö3-3)
**Amaç:** Robot istasyona yerleştikten sonra şarj en geç 5 s içinde kendiliğinden başlar.
**Ön koşul:** Kalibrasyon, İstasyon noktası kayıtlı (T6).
**Başlar:** "Testi Başlat" (robot 30 cm yaklaşma bölgesinde). **Biter:** `charging_started` alındığında, varış (T7) da tespit edildiyse otomatik; ya da "Testi Bitir"; ya da 60 s zaman aşımı [U] → Kaldı.

| Ölçüm | Kaynak | Eşik |
|---|---|---|
| Varış anı t_varış (T7) | Kamera | tespit edildi |
| Şarj başlangıç anı t_şarj (T8) | Telemetri olayı | tespit edildi |
| Şarj gecikmesi Δ = t_şarj − t_varış | Hesap | **Δ ≤ 5,0 s [Ş]** |
| Şarj başladığında robot istasyon noktasına ≤ 0,10 m mi | Kamera | **evet [U]** (şarjın istasyonda başladığını doğrular) |
| Yerleşmede eğim, yaklaşma süresi, pil başta/sonda | Telemetri + saat | [B] |

**Geçti:** Δ ≤ 5,0 s, şarj istasyonda başladı ve O1–O3. Δ negatifse (şarj, işaretçi 0,10 m'ye girmeden hemen önce başladıysa) robot şarj anında istasyonda olduğu sürece **Geçti**; rapor Δ'yı olduğu gibi gösterir.

## G4 Bütünleşik Görev (Modül E · Ö5)
**Amaç:** Puanlanan bütünleşik görevin (Ö5) adımları sırayla tamamlanır.
**Ön koşul:** Kalibrasyon, İstasyon noktası kayıtlı.
**Başlar:** "Testi Başlat". **Biter:** A5 tamamlanınca otomatik; ya da "Testi Bitir"; ya da 300 s zaman aşımı [U] → Kaldı.

| Adım | Ölçüm | Kaynak | Eşik |
|---|---|---|---|
| A1 Başlangıç dengesi | Hareketsiz denge süresi | Kamera + telemetri | [B] (yalnız 5.3'teki önerilen görevde var; puanlanan Ö5'te yok) |
| A2 Hedefe taşıma | Başlangıçtan en uzak noktaya mesafe | Kamera | **≥ 0,80 m [U]** ("yaklaşık 1 m") |
| A3 Yön değiştirme | `yaw_deg`'de başlangıca göre en büyük değişim | Telemetri | **≥ 45° [U]** |
| A4 Hedefte bekleme | A2'den sonra ilk hareketsiz aralık, kutu robotta | Kamera (T1, T9) | **≥ 5,0 s [Ş]** (Ö5: "kutuyu düşürmeden 5 s bekler") |
| A5 Şarj | G3 kuralı (varış + Δ ≤ 5 s, istasyonda) | Kamera + telemetri olayı | **[Ş]** |
| — | Adım süreleri, toplam süre ve yol | Saat + kamera | [B] |

**Geçti:** A2 → A3 → A4 → A5 bu sırayla (A2 ile A3 sırası serbest, ikisi de A4'ten önce) ve O1–O3.

---

## Zaman aşımları ve kayıt süresi [U]
| Görev | Otomatik bitiş | Zaman aşımı |
|---|---|---|
| G1 | 32 s | – |
| G2 | Hareketten sonra 3 s hareketsiz | 60 s |
| G3 | Varış + şarj olayı | 60 s |
| G4 | A5 | 300 s |

Video kaydı en az 5 dakikayı (G4 zaman aşımı) kesintisiz desteklemelidir.

## Diğer ekiplerden gerekenler
Ayrıntı: `docs/ekip-talepleri.md`. Mekanik ekip: robot (ID 0), istasyon (ID 1) ve **kutu (ID 2)** işaretçileri. Elektronik ekip: telemetriye `yaw_deg`, anında gönderilen **`charging_started` / `charging_stopped`** olayları (protokol v0.2).

## Kararlar
| Tarih | Karar | Kaynak |
|---|---|---|
| 23.11.2026 | Kutu durumu kutu işaretçisiyle otomatik; beyan yalnız belirsizlikte | Sena |
| 23.11.2026 | Yön açısı robot telemetrisinden (`yaw_deg`) | Sena |
| 23.11.2026 | Şarj başlangıcı robotun anında gönderdiği olayla | Sena |
| 23.11.2026 | Şartnameden sıkı eşikler (G1 uzaklaşma, G2 yanal sapma, G3 eğim) yalnız bilgi | Sena |
| 23.11.2026 | G4'te A1 bilgi, A4 (hedefte 5 s) şartname kriteri: puanlanan Ö5 sırası esas alındı | PO (Sena'ya bildirildi) |
