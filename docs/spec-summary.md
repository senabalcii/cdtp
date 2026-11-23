# Şartname Özeti – Mobil Uygulama (Modül D)

Kaynak: "YTÜ EEF ÇDTP – İki Tekerlekli Ev İçi Hasta Destek Robotu", Proje Teknik Şartnamesi, sürüm 24 Eylül 2026 (v14).
Bu dosya yalnız mobil uygulamayı ilgilendiren kısımları özetler. Çelişki olursa şartnamenin kendisi geçerlidir.

## Modül D – Minimum çıktı (Bölüm 2)
- Robotun **şarj durumunun** telefonda bildirilmesi.
- Robot sensörlerinden gelen **güncel eğim açısının** gösterilmesi.
- **Telefon kamerasıyla** robot hareketlerinin tespiti, görev takibi ve raporlama.

## 5.2 Mobil kamera tabanlı değerlendirme uygulaması
1. Test öncesi telefon, robotun hareket alanını görecek şekilde **sabit** konuma konur; robot dengede ve hareketsizdir.
2. Kullanıcı uygulamadan robotla **kablosuz bağlantıyı doğrular**; şarj ve eğim bilgisi gösterilir.
   - Veri **1 Hz** sıklıkla alınır.
   - Uygulama çalışırken bağlantı **2 s'den fazla kopmamalı**.
3. Kullanıcı arayüzden **görevi seçer**.
4. Şarj durumu; kamera (robotun istasyona göre konumu), eğim (istasyona yerleşme durumu) ve pil düzeyi ile ölçülür.
5. **"Testi Başlat"** → başlangıç zaman damgası alınır, kamera kaydı başlar.
6. Görev sırasında: kamerayla konum/hareket takibi, canlı şarj ve eğim, **geçen süre sayacı**.
7. Canlı **hareket bilgisi**: hareket ediyor / dönüyor / statik denge / toparlanma (denge bulma). Canlı **yön bilgisi**: ileri / geri / sağ / sol.
8. **"Testi Bitir"** butonu veya önceden tanımlı **bitiş koşulunun otomatik tespiti** ile test sonlanır.
9. Otomatik değerlendirme metrikleri: süre (**±2 s** tolerans), kat edilen mesafe (**0,8–1,2 m**), hareket yönü, robotun son konumu, taşınan eşyanın durumu → **geçti/kaldı**.
10. Sonuç; **video veya zaman damgalı kayıt**, ölçülen değerler ve geçti/kaldı kararıyla, **sonradan elle değiştirilemeyecek** biçimde saklanır.

## Test edilecek görevler
| Görev | Modül | Başarı metriği |
|---|---|---|
| Statik Denge | A | 30 s dengede kalmak |
| Robot Yönlendirmesi | B | Doğru yön ve kat edilen mesafe 0,8–1,2 m |
| Şarj Etme | C | Şarj başlangıcının 5 s içinde tespiti |
| Bütünleşik Görev | E | İlaç kutusunun başarıyla taşınması |

## Önerilen bütünleşik görev (5.3)
5 s denge → eldiven komutlarıyla ~1 m ilerle ve yön değiştir → yükü düşürmeden tamamla → şarj istasyonu yaklaşma bölgesine gel → otonom yerleşme → otomatik şarj başlar → **uygulama test kaydını ve geçti/kaldı sonucunu üretir**.

## Puanlama – Ö4 Mobil görsel ölçüm ve değerlendirme (20 puan, her madde 5 / 0)
1. Robotla kablosuz iletişim; şarj ve güncel eğim canlı gösterilir; iletişim **1 Hz**.
2. Robotun hareket ve yön bilgisi **kameradan** tespit edilir, anlık gösterilir.
3. Seçilen göreve göre başarının **otomatik** değerlendirilmesi.
4. Her test **video veya zaman damgalı kayıtla otomatik rapor** üretir; sonuç sonradan elle "geçti" yapılamaz.

## Ö5 – Bütünleşik görev (20 puan)
4 bağımsız tekrar. Puanlanan sıra: robot ilaç kutusuyla başlar → eldiven komutlarıyla **hedef noktaya gider** → **kutuyu düşürmeden 5 s bekler** → şarj istasyonuna yönelir → insan müdahalesi olmadan şarjı başlatır → mobil uygulama sonuç kaydı üretir. (Not: 5.3'teki önerilen görev farklı sırada, başta 5 s denge ile başlar.) Her tekrarın tam sayılması için **mobil uygulamanın sonuç kaydı üretmesi** gerekir. → Uygulama arka arkaya 4 testi sorunsuz kaydetmeli.

## Diğer ilgili kurallar
- Kabul testinde robota **telefondan manuel komut verilemez** (5.1). Uygulamada sürüş kontrolü olmamalı ya da testte kapalı olmalı.
- Süre için jüri kronometresi referanstır; mesafe için hassas fiziksel işaret gerekmez, uygulama kendi kamerasıyla ölçer (7).
- Final değerlendirmesi başladıktan sonra firmware/parametre değiştirilemez (4.1) → uygulamanın eşikleri testten önce sabitlenmeli.
- Geliştirme ortamı, görüntü işleme algoritması ve rapor arayüzü serbest (4.2).
- Takvim (10): 2–4. hafta uygulama iskeleti, 7–10. hafta görsel takip ve ölçüm, 12–13. hafta prova.
