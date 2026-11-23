# Görev Değerlendirme Kriterleri

Sahibi: PO. Durum: **Taslak – Sena onayı bekliyor** (23.11.2026)

Her görev için uygulamanın **neyi, hangi kaynaktan, hangi eşikle** ölçtüğü ve **geçti** kararını nasıl verdiği.
Eşiklerin sayısal değerleri `app/lib/core/spec_config.dart` içindedir; bu tablo ile birebir aynı olmalıdır.

**Etiketler:**
- **[Ş]** Şartnameden gelen zorunlu kriter → kararı belirler.
- **[U]** Uygulamanın ölçüm için seçtiği yardımcı kural (şartnamede sayı yok) → kararı belirler, eşik ayarlanabilir.
- **[B]** Yalnız bilgi amaçlı gösterilir → kararı etkilemez.

## Ortak kurallar (tüm görevler)
| # | Kural | Kaynak | Eşik |
|---|---|---|---|
| O1 | Süre, "Testi Başlat" anından ölçülür; jüri kronometresine göre doğruluk | Telefon saati | ±2 s **[Ş]** |
| O2 | Robot bağlantısı test boyunca 2 s'den uzun kopmaz | Telemetri `seq` + zaman | ≤ 2 s **[Ş]** · kopma olursa raporda gösterilir, karar **Kaldı** |
| O3 | Telemetri sıklığı | Telemetri | ≈ 1 Hz **[Ş]** · ortalama raporda **[B]** |
| O4 | Robot düşmedi | Eğim + telemetri `state` | \|eğim\| < 45° ve `state ≠ fallen` **[U]** |
| O5 | İlaç kutusu robotta | Test sonu **kullanıcı beyanı** (S5) | "Kutu robotta" **[Ş]** (şartname 7: kutu düşerse alt test başarısız) |
| O6 | Kayıt üretildi ve mühürlendi | Uygulama | Video + JSON + SHA-256 **[Ş]** |

> O2, O4, O5, O6 sağlanmazsa görev kriterlerine bakılmaksızın sonuç **Kaldı**.

---

## G1 Statik Denge (Modül A · Ö1-1)
**Amaç:** Robot 30 s boyunca yerinde dengede kalır.
**Başlangıç:** "Testi Başlat". **Bitiş:** denge süresi 30 s'ye ulaşınca otomatik ya da "Testi Bitir".

| Ölçüm | Kaynak | Geçti eşiği |
|---|---|---|
| Kesintisiz denge süresi | Saat; düşme (O4) olunca sayaç durur | ≥ 30,0 s **[Ş]** |
| Yerinde kalma: başlangıç noktasından en büyük uzaklaşma | Kamera (ArUco) | ≤ 0,15 m **[U]** |
| En büyük \|eğim\| | Telemetri | **[B]** |
| Eğim standart sapması | Telemetri | **[B]** |

**Geçti:** denge süresi ≥ 30 s **ve** uzaklaşma ≤ 0,15 m **ve** ortak kurallar.

## G2 Robot Yönlendirmesi (Modül B · Ö1-2, Ö1-3)
**Amaç:** Robot seçilen yönde (İleri / Geri) yaklaşık 1 m gider ve durur.
**Başlangıç:** "Testi Başlat" (beklenen yön S2'de seçilir). **Bitiş:** robot ≥ 3 s hareketsiz kalınca otomatik ya da "Testi Bitir".

| Ölçüm | Kaynak | Geçti eşiği |
|---|---|---|
| Hareket yönü | Kamera: yer değiştirmenin robotun başlangıç yönelimine göre işareti | = beklenen yön **[Ş]** |
| Net kat edilen mesafe (başlangıç → son konum) | Kamera | 0,80 – 1,20 m **[Ş]** |
| Yanal sapma (yön eksenine dik) | Kamera | ≤ 0,25 m **[U]** |
| Son konumda durma süresi | Kamera | ≥ 3 s **[Ş]** (Ö1: "1 m gidip 3 s durma") |
| Toplam süre, ortalama hız | Saat + kamera | **[B]** |

**Geçti:** yön doğru **ve** mesafe 0,80–1,20 m **ve** yanal sapma ≤ 0,25 m **ve** ≥ 3 s durma **ve** ortak kurallar.

## G3 Şarj Etme (Modül C · Ö3-3)
**Amaç:** Robot istasyona yerleştikten sonra şarj en geç 5 s içinde kendiliğinden başlar.
**Ön koşul:** Kalibrasyonda istasyonun konumu tanımlanır (istasyona yapıştırılan ikinci ArUco işaretçisi ile).
**Başlangıç:** "Testi Başlat" (robot 30 cm yaklaşma bölgesinde). **Bitiş:** `charging=true` görülünce otomatik, en geç 60 s sonra zaman aşımı.

| Ölçüm | Kaynak | Geçti eşiği |
|---|---|---|
| Yerleşme anı t_yerleşme | Kamera: robot istasyon noktasına ≤ 0,10 m **[U]** ve 1 s hareketsiz | tespit edildi |
| Şarj başlama anı t_şarj | Telemetri `battery.charging` ilk `true` | tespit edildi |
| Şarj gecikmesi Δ = t_şarj − t_yerleşme | Hesap | ≤ 5,0 s **[Ş]** |
| Yerleşme sırasında eğim kararlılığı | Telemetri, son 1 s | \|eğim\| ≤ 15° **[U]** |
| Yaklaşma süresi (başlangıç → yerleşme) | Saat | **[B]** |
| Pil düzeyi başta / sonda | Telemetri | **[B]** |

**Geçti:** yerleşme tespit edildi **ve** Δ ≤ 5 s **ve** ortak kurallar. Şarj, yerleşmeden önce başlarsa (Δ < 0) **Kaldı** (robot elle mi yerleştirildi şüphesi, raporda not).

## G4 Bütünleşik Görev (Modül E · Ö5)
**Amaç:** Önerilen bütünleşik görevin (şartname 5.3) tüm adımları sırayla tamamlanır.
**Başlangıç:** "Testi Başlat". **Bitiş:** şarj başlayınca otomatik ya da "Testi Bitir"; zaman aşımı 180 s.

| Adım | Ölçüm | Kaynak | Geçti eşiği |
|---|---|---|---|
| A1 Başlangıç dengesi | Hareketsiz denge süresi | Kamera + telemetri | ≥ 5 s **[Ş]** |
| A2 Taşıma | Başlangıçtan en uzak noktaya mesafe | Kamera | ≥ 0,80 m **[U]** ("yaklaşık 1 m") |
| A3 Yön değiştirme | Yönelimde en büyük değişim | Kamera | ≥ 45° **[U]** |
| A4 İstasyona yerleşme | G3'teki yerleşme kuralı | Kamera | tespit edildi |
| A5 Şarj başlangıcı | Δ = t_şarj − t_yerleşme | Telemetri | ≤ 5 s **[Ş]** |
| A6 Yük | O5 kullanıcı beyanı | S5 | Kutu robotta **[Ş]** |
| — | Adım süreleri, toplam süre, toplam yol | Saat + kamera | **[B]** |

**Geçti:** A1–A6 **sırayla** sağlandı **ve** ortak kurallar. Raporda her adımın zamanı ve ölçülen değeri listelenir.

---

## Ekiplerden gerekenler
- **Mekanik:** Robot üzerinde kameraya bakan 10 cm ArUco işaretçisi; **şarj istasyonu üzerinde ikinci bir işaretçi** (G3, G4 için).
- **Elektronik:** `battery.charging` bilgisinin CHG/STAT sinyalinden okunması (protokol v0.1).

## Açık sorular
- [U] eşikleri (0,15 m, 0,25 m, 0,10 m, 45°, 15°) ilk deneylerden sonra kalibre edilecek; Sena onayıyla değiştirilir.
