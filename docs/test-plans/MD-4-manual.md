# MD-4 Manuel test planı — canlı panelin 1,5 m'den okunması

**Neden manuel:** "Ekran 1,5 m uzaktan okunabilir" kriteri (MD-4 K4) gerçek ekran boyutu, parlaklık ve görme mesafesine bağlı. Otomatik testler yalnız yazı boyutunun 36 sp olduğunu ve küçük ekranda küçülmediğini doğruluyor (`app/test/acceptance/md4_readability_test.dart`).

**Gerekenler:** Telefon (mümkünse ekibin finalde kullanacağı), dizüstünde sahte robot (`docs/test-plans/MD-3-manual.md` Hazırlık adımları), mezura, gözlüğü/lensi takılı 2 kişi (biri uygulamayı bilmesin).

**Süre:** ~10 dk. Sonuçları en alttaki tabloya yazın.

## Hazırlık
1. Sahte robotu `--scenario normal` ile başlatın, uygulamada bağlanıp **Devam** ile Ana Panel'i açın.
2. Telefonu masaya, jüri masasındaki gibi dik (bir bardağa/standa yaslanmış) koyun. Ekran parlaklığı otomatik, yazı boyutu sistem varsayılanı.
3. Mezurayla telefondan **1,5 m** ölçüp yere işaret koyun.

## Adımlar
| # | Ne yapılır | Beklenen |
|---|---|---|
| 1 | Uygulamayı bilmeyen kişi 1,5 m'deki işaretten ekrana baksın; pil yüzdesini ve eğimi yüksek sesle okusun. Siz ekranla karşılaştırın. | Pil (ör. `82 %`) ve eğim (ör. `-1,8°`, virgül ve 1 ondalık dahil) doğru okunur; 3 deneme, 3'ü de doğru. |
| 2 | Sahte robotu `--scenario charging` ile başlatın (8. saniyede şarj başlar); aynı kişi 1,5 m'den "şarj oluyor mu?" sorusunu cevaplasın. | Yeşil şimşek + "Şarj oluyor" görülür, cevap doğru. |
| 3 | Sahte robotu `--scenario fall` ile başlatın (eğim saniyede 6° artar, 60°'de durur); ~3 s sonra 1,5 m'den "eğim uyarısı var mı, ibre hangi yöne?" sorulsun. | Turuncu değer + ⚠ "10° üzeri" görülür; ibrenin yönü (sağ) doğru söylenir; 30°'den sonra ibre sağ uçta durur, sayı artmaya devam eder. |
| 4 | Sahte robotu **Ctrl+C** ile durdurun; 3 s sonra 1,5 m'den "veri canlı mı?" sorulsun. | Gri değerler ve "Bağlantı yok – son bilinen değerler" ayırt edilir; "Şarj oluyor" görünmez. |
| 5 | Adım 1–4'ü **koyu temada** (telefonun koyu modu açık) tekrarlayın. | Aynı sonuçlar; gri (bayat) değerler hâlâ okunur. |
| 6 | Telefonun yazı boyutunu en büyüğe alın (Android: Ayarlar › Ekran › Yazı tipi boyutu; iOS: Erişilebilirlik › Ekran ve Metin Boyutu › Daha Büyük Metin), Ana Panel'e dönün; robotu durdurup başlatarak **Zayıf** ve **Koptu** durumlarını görün. | Kesik/taşan metin, sarı-siyah çizgi yok; rozet metni tam okunur. (İnceleme Z1 düzeltilmeden bu adım "Zayıf" durumunda kalabilir.) |
| 7 | Güneş alan ya da çok aydınlık bir ortamda (pencere kenarı) adım 1'i tekrarlayın. | Değerler okunur. Okunmuyorsa not alın (tasarım için bilgi; kriterin dışı). |

## Sonuç
| # | Geçti / Kaldı | Not (telefon modeli, ekran boyutu) |
|---|---|---|
| 1 | | |
| 2 | | |
| 3 | | |
| 4 | | |
| 5 | | |
| 6 | | |
| 7 | | |
