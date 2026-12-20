# MD-8 Manuel test planı: ArUco takibi gerçek telefonda

**Neden manuel:** Otomatik testlerde OpenCV ile üretilmiş kareler ve tam doğru kamera parametreleri kullanıldı (`docs/test-reports/MD-8.md`). Telefonda farklı olan şeyler şunlar:
- gerçek mercek (görüş açısı, bozulma),
- video sıkıştırma ve otomatik pozlama,
- basılı işaretçinin ölçüsü,
- robotun denge salınımı,
- ARM üzerinde kare başına işlem süresi.

K2 (gerçek videoda 1 m ± 5 cm) ve K7 (robot dururken 2–3 m'den titreşim) ancak burada doğrulanır.

**Gerekenler:**
- Android telefon ve iPhone (finalde kullanılacak olan dahil). Telefonda geliştirici derlemesi olmalı (MD-15); bu derleme `MotionTracker` örneklerini ve olaylarını JSON olarak dışa aktarabilmeli. Dışa aktarma yoksa Developer'dan geçici bir "izi paylaş" düğmesi isteyin.
- Telefon için tripod (ya da sabit bir raf).
- **5 m'lik metre ve maskeleme bandı.**
- Mat kâğıda basılmış işaretçiler:
  - ID 0, 10 cm
  - ID 1, 10 cm
  - ID 2, 6 cm
  - Her birinin çevresinde en az 1 cm beyaz boşluk olmalı (ekip-talepleri M1, M2, M4).
- Basımdan sonra kenar uzunluğunu cetvelle **mm hassasiyetinde** ölçüp yazın. Kâğıt %2 küçük basıldıysa bütün mesafeler %2 kısa çıkar.
- Gerçek robot (K7 için). Robot yoksa işaretçiyi bir kutuya yapıştırın; 1–5. adımları yine de yapın.
- Sahte robot `--scenario normal` (bağlantı kapısı için).

**Süre:** telefon başına ~45 dk. Sonuçları en alttaki tabloya yazın.

## Hazırlık

1. Telefonu tripoda, yerden **0,8 m** yükseğe ve hafif aşağı bakacak şekilde (~10°) yerleştirin. Kamerayı yatay (16:9) tutun. Telefonun bu açıyla ilk kez kullanıldığını not edin.
2. Yere bantla bir başlangıç çizgisi ve ondan **tam 1,00 m** ötede bir bitiş çizgisi çekin. Metreyi gergin tutun, iki çizgiyi bantla işaretleyin. Ayrıca 0,80 ve 1,20 m çizgilerini de çekin.
3. İşaretçiyi bir kutunun (ya da robotun) kameraya bakan yüzüne, **0,35 m** yüksekliğe, dik ve düz yapıştırın. Hangi yüze yapıştırdığınızı yazın (M5). Uygulamada yüz şimdilik sabit "ön" (inceleme Ö9). Sağ yüze yapıştırdıysanız yalnız mesafe sonuçları geçerlidir; ileri/geri işareti geçerli değildir.

## Adımlar

| # | Ne yapılır | Beklenen |
|---|---|---|
| 1 | **Yanal 1 m, 2,5 m'de.** Kutuyu kameradan 2,5 m uzağa, başlangıç çizgisine koyun; işaretçi kameraya baksın. Testi başlatın, 2 s bekleyin. Kutuyu çizgiye paralel olarak 1,00 m kaydırıp bitiş çizgisinde durdurun, 3 s bekleyin, bitirin. Aynı şeyi **3 kez** yapın. | Dışa aktarılan izdeki son konumun uzunluğu √(x²+y²) her denemede **0,95–1,05 m**. Üç değeri de yazın. "İşaretçi görünmüyor" şeridi hiç çıkmamalı. `moveStarted` olayı bir kez gelmeli ve değeri ≥ 0,10 olmalı. |
| 2 | **Yanal 1 m, 2,0 m ve 3,0 m'de.** 1. adımı 2,0 m ve 3,0 m uzaklıkta birer kez yapın. | 0,95–1,05 m. 3 m'de sapma büyürse not edin. |
| 3 | **Kameraya doğru 1 m.** Kutuyu kameraya bakacak şekilde 3,0 m'ye koyun, kameraya doğru 1,00 m (2,0 m'ye kadar) itin. 3 kez yapın. | 0,95–1,05 m. Bu yön görüş açısı hatasına en duyarlı olanıdır: %5 açı hatası 5 cm eder (inceleme Ö9). Sistematik olarak kısa ya da uzun çıkıyorsa yüzdesini yazın; bu değer MD-7 kalibrasyonunun girdisidir. |
| 4 | **Çapraz 1 m.** Kutu 30–45° dönük dursun ve kendi doğrultusunda 1,00 m ilerlesin (yere çapraz çizgi çekin). | 0,95–1,05 m. Yön açısı (`headingDeg`) başta ve sonda aynıysa ±5° içinde olmalı. |
| 5 | **0,80 / 1,20 m sınırları.** 1. adımı 0,80 m ve 1,20 m ile birer kez yapın. | Ölçülen değer ±5 cm içinde olmalı. MD-10 geldiğinde aynı videolar G2 sınır denemesi için saklanacak; dosyaları atmayın. |
| 6 | **Durağan işaretçi, 2 / 2,5 / 3 m (yalnız ArUco gürültüsü).** Kutuyu sabit bırakın, her uzaklıkta 20 s test kaydedin. | İzde, her 1 s'lik penceredeki en büyük ikili konum farkı **≤ 0,01 m** olmalı (otomatik testte 3 m'de 3,6 mm çıktı). En büyük değeri yazın. `moveStarted` gelmemeli. |
| 7 | **K7: Robot dengede dururken, 2–3 m.** Gerçek robotu dengede bırakın, işaretçisi kameraya baksın. 2,0 / 2,5 / 3,0 m'de 30'ar s Statik Denge testi kaydedin. | Her 1 s'lik penceredeki en büyük ikili uzaklığın (T1 aralığı) **en büyüğünü** ve **%95'lik değerini** yazın. Değer 0,03 m'yi aşıyorsa sonuç Kaldı ve not "T1 eşiği Sena onayıyla güncellenecek" (backlog K7). Robotun ileri-geri salınım genliğini videodan da tahmin edin. |
| 8 | **Kare süresi.** 6. ve 7. adımlarda geliştirici derlemesinin kare sayacına bakın (`framesAnalysed` ÷ test süresi). Mümkünse işçide ölçülen ms/kare değerini de okuyun (Developer'dan geçici log). Bir kez de işaretçiyi kapatıp 10 s tam kare taramasını ölçün. | İşaretçi görünürken (pencereli tarama) **≥ 12 analiz/s**. Tam kare taramada ≥ 8 analiz/s. ms/kare değerini yazın (CI'da x86: tam kare 22–31 ms, pencere 2,5–10 ms). Bu sürede S4 sayacı takılmamalı. Telefon 5 dk sonunda ısınıyor mu, not edin. |
| 9 | **Işık.** 1. adımı (2,5 m) şu koşullarda birer kez tekrarlayın: (a) yalnız tavan lambası, (b) yandan pencere ışığı (işaretçinin yarısı gölgede), (c) loş ortam (tek lamba, 3 m uzakta), (d) işaretçiye doğrudan parlama (lamba arkadan, kâğıt parlıyor). | (a)–(c): 0,95–1,05 m, şerit çıkmamalı. (d): Parlama varsa kayıplar olabilir; şeridin kaç kez çıktığını ve sonucu yazın. Parlıyorsa mat kâğıdın gerekli olduğu ekip-taleplerine not edilir. |
| 10 | **Kayıp şeridi.** Testin ortasında işaretçiyi elinizle (a) 0,5 s, (b) 2 s kapatın. Bir test de işaretçi baştan kapalıyken başlatılsın, 3 s sonra açılsın. | (a): Şerit çıkmamalı. (b): ~1 s sonra turuncu "İşaretçi görünmüyor" şeridi çıkmalı, elinizi çekince kaybolmalı. Baştan kapalı: 1 s sonra şerit çıkmalı. TalkBack/VoiceOver açıkken şerit sesli okunmalı. İzde (b) için `markerLost` olayı olmalı. Baştan kapalı durumda olay **yok** (inceleme Z3); bunu not edin. |
| 11 | **Kutu (T9).** ID 2'yi robot/kutu üstüne, ID 0'ın yanına koyun. 2,5 m'de: (a) robotla birlikte 1 m taşıyın, (b) kutuyu 15 cm kaydırın, (c) kutuyu 35 cm öteye yere bırakın. | (a): Olay yok. (b): `boxWarning`, `boxFallen` yok. (c): `boxFallen`. Ayrıca bir kez kutu işaretçisini 0,1 s elinizle kapatıp açın: `boxFallen` gelmemeli (Z4 açıkken gelebilir; not edin). |
| 12 | **Açık tema.** Telefonu açık temaya alın, 10(b)'yi tekrarlayın, şeride 1,5 m'den bakın. | Metin okunabiliyor mu? (inceleme Ö11: kontrast 3,47:1). Yazın. |

## Sonuçlar

| # | Android (model) | iPhone (model) | Not |
|---|---|---|---|
| Basılı kenar (mm) | | | |
| 1 (3 değer) | | | |
| 2 (2,0 / 3,0 m) | | | |
| 3 (3 değer) | | | |
| 4 | | | |
| 5 (0,80 / 1,20) | | | |
| 6 (mm, 2 / 2,5 / 3 m) | | | |
| 7 (en büyük / %95, m) | | | |
| 8 (analiz/s, ms/kare) | | | |
| 9 (a–d) | | | |
| 10 | | | |
| 11 | | | |
| 12 | | | |
