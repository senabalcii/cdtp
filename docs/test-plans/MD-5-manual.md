# MD-5 Manuel test planı — test akışı gerçek telefonda

**Neden manuel:** Basılı tutma hissi, sayacın gerçek kronometreyle uyumu, ekranın test boyunca açık kalması ve uzaktan okunurluk widget testlerinde ölçülemiyor. Otomatik kısım: `docs/test-reports/MD-5.md`.

**Gerekenler:** Telefon (finalde kullanılacak olan), dizüstünde sahte robot (`docs/test-plans/MD-3-manual.md` Hazırlık), ikinci bir telefonda kronometre, mezura. Telefonun ekran zaman aşımı **varsayılanında** (çoğunlukla 30 s) kalsın.
**Süre:** ~15 dk. Sonuçları en alttaki tabloya yazın.

## Hazırlık
1. Sahte robotu `--scenario normal` ile başlatın; uygulamada bağlanıp Ana Panel'i açın.

## Adımlar
| # | Ne yapılır | Beklenen |
|---|---|---|
| 1 | Görev seçmeden ve robot kapalıyken Başlat'a bakın; sonra robotu açıp **Statik Denge**'yi seçin. Ardından Yönlendirme, Şarj, Bütünleşik'i seçin. | Robot kapalı: "Robot bağlı değil". Statik Denge: Başlat etkin + "kamera ölçümleri raporda yer almayacak". Diğer üçü: "Kalibrasyon gerekli". |
| 2 | "Geçme kriterleri ›" ile S2b'yi açın, dört sekmeyi gezin, sonuna kadar kaydırın. | Eşikler büyük ve okunur; ŞARTNAME/UYGULAMA etiketleri, ortak şartlar, zaman aşımı satırı görünür; metin kesilmiyor. |
| 3 | Statik Denge ile **Testi Başlat**'a basarken aynı anda ikinci telefondaki kronometreyi başlatın. | S4 koyu temada açılır, KAYIT + görev adı, sayaç 0,1 s adımlarla akıcı ilerler (takılma yok). |
| 4 | Kronometre 60 s'yi gösterince "Testi Bitir"i **1 s** basılı tutun; bırakır bırakmaz kronometreyi durdurun. Sayacın son değerini (S2'deki bildirimde) kronometreyle karşılaştırın. | Fark ≤ 1 s (şartname ±2 s; basılı tutma ~1 s ekler). Not: otomatik 32 s bitişi henüz yok (MD-13), test yalnız "Testi Bitir" ile biter. |
| 5 | Yeni bir testte "Testi Bitir"e (a) kısa dokunun, (b) yarım saniye basıp bırakın, (c) basılıyken parmağı düğmenin dışına kaydırın, (d) 1 s basılı tutun. Telefonun geri tuşuna/kenardan geri hareketine de deneyin. | (a)(b) bitirmez, çubuk boşalır; (d) çubuk dolunca biter; geri hareketi S4'ten çıkarmaz. (c)'de ne olduğunu not edin. Basılı tutma "doğal" hissettiriyor mu? (1 s kısa/uzun?) |
| 6 | Yeni bir test başlatın ve telefona **hiç dokunmadan** 2 dakika bekleyin. | Ekran **kararmamalı**, sayaç görünür kalmalı. (İnceleme Z1 düzeltilmeden ekran ~30 s'de kararır → Kaldı.) |
| 7 | Test sürerken sahte robotu **Ctrl+C** ile durdurun, 5 s sonra yeniden başlatın. | ≈ 2 s içinde kırmızı "Robot bağlantısı koptu – kayıt sürüyor" şeridi; sayaç durmaz; robot dönünce şerit kalkar; test bitirilebilir. |
| 8 | Kalibrasyon olmadan Yönlendirme seçilemediği için (MD-7 yok) bu adımı geliştirici derlemesinde, kalibrasyon "hazır" verilmiş sürümle yapın: Yönlendirme → **Geri** → Başlat. | S4 başlığı "Robot Yönlendirmesi · Geri"; bitişte bildirimde görev adı. |
| 9 | S4'ü masaya dik koyup 1,5 m'den bakın (açık ortam). | Sayaç, pil, eğim ve bağlantı okunur; şerit uzaktan fark edilir. |
| 10 | Telefonun yazı boyutunu en büyüğe alıp S2, S2b ve S4'e bakın. | Kesik/taşan metin yok; Başlat ve Bitir ekranda; S4 durum satırında değerlerin harf ortasından bölünüp bölünmediğini not edin (inceleme Ö8). |
| 11 | TalkBack/VoiceOver açıkken S4'te "Testi Bitir"e gidin. | "Testi Bitir, bitirmek için 1 saniye basılı tutun" okunur; çift dokunup basılı tutunca test biter, tek çift dokunuş bitirmez. |

## Sonuç
| # | Geçti / Kaldı | Not (telefon modeli, Android/iOS sürümü) |
|---|---|---|
| 1 | | |
| 2 | | |
| 3 | | |
| 4 | | Uygulama: ___ s, kronometre: ___ s |
| 5 | | |
| 6 | | |
| 7 | | |
| 8 | | |
| 9 | | |
| 10 | | |
| 11 | | |
