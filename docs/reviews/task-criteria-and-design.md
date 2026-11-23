# İnceleme: Görev değerlendirme kriterleri ve tasarım (Rev 3)

- **İnceleyen:** Reviewer + Tester rolü (yazarlardan ayrı alt ajan), 23.11.2026
- **İncelenen:** `main` @ `12eed32` — `docs/task-criteria.md`, `docs/backlog.md` (MD-5, MD-7, MD-10, MD-13), `docs/design/screens/*.md`, `docs/design/tokens.md`, `app/lib/core/spec_config.dart`, tasarım canvas'ı (`S2-Panel`, `S2b-GorevDetay`, `S4-CanliTest`, `S5-YukDurumu`, `S6-Sonuc`, `Gorev-Kriterleri`, `S3`, `S7` `.dc.html`)
- **Referans:** Şartname PDF v14 (24.09.2026) — 2, 4.1, 4.3, 5.2, 5.3, 7, 8 (Ö1–Ö5)
- **Karar:** **Düzeltme gerekli** — 9 zorunlu bulgu. Bunlar MD-10 (değerlendirme motoru) başlamadan `docs/task-criteria.md`'de netleştirilmeli; çoğu PO/Sena kararı gerektirir (eşik yorumu, kapsam). Kod etkilenmiyor (MD-10 henüz başlamadı).
- Test senaryoları: `docs/test-plans/task-criteria-scenarios.md`

## Özet
Kriter dokümanı iyi bir temel: her ölçümün kaynağı, eşiği ve etiketi var; [Ş]/[U]/[B] ayrımı jüriye anlatılabilir. Ancak (1) birkaç kuralın tanımı deterministik test yazmaya yetmiyor (hareketsizlik, "net mesafe", yerleşme anı, istasyon noktası), (2) bazı [U] kuralları jüri "Geçti" derken uygulamanın "Kaldı" demesine yol açabilecek kadar sıkı veya fiziksel olarak ters (G3'te Δ < 0 → Kaldı, 1 Hz örneklemeyle 5,0 s sınırı, O2'nin görevi düşürmesi), (3) Ö5'teki "hedefte 5 s bekleme" adımı kriterlerde yok, (4) tasarım canvas'ı "ortak kurallar"ı dokümandan farklı yorumluyor.

---

## Zorunlu bulgular

**Z1 — Ö5'in "hedefte 5 s bekleme" adımı eksik (şartname uyumsuzluğu)** — `task-criteria.md` G4 tablosu, `spec-summary.md` Ö5 bölümü
Ö5 (puanlanan test): "robot ilaç kutusuyla başlar; giyilebilir arayüz komutlarıyla **hedef noktaya gider; kutuyu düşürmeden 5 s bekler**; şarj istasyonuna yönelir; … şarjı başlatır". 5.3 (önerilen görev) ise 5 s dengeyi **başa** koyuyor. Kriterlerde yalnız A1 "Başlangıç dengesi ≥ 5 s [Ş]" var; Ö5'in hedefteki 5 s beklemesi hiçbir adımda ölçülmüyor. `spec-summary.md` Ö5 maddesi bu sırayı da atlamış (kaynağı muhtemelen bu).
**Gerekli:** A2 ile A4 arasına "A2b Hedefte bekleme: ≥ 5 s hareketsiz [Ş] (Ö5)" eklensin; A1'in [Ş] mi (5.3) yoksa [B]/[U] mi olacağı Sena'ya sorulsun (iki şartname bölümü farklı sıra veriyor → şartname yorumu = Sena kararı). Öneri: puanlanan metin Ö5 olduğu için A2b [Ş], A1 [U] (5.2 zaten "robot dengede ve hareketsiz konumlandırılır" diyor). `spec-summary.md` Ö5 satırı düzeltilsin.

**Z2 — "Hareketsiz" tanımı ve eşiği yok** — G1 (dolaylı), G2 "≥ 3 s durma" ve bitiş, G3 "1 s hareketsiz", G4 A1 (ve Z1'deki A2b)
Dengeleyen iki tekerlekli robot yerinde dururken de birkaç cm ileri-geri salınır; "hareketsiz"in sayısal tanımı (ör. kayan 1 s pencerede işaretçi konumu değişimi ≤ X cm ve yönelim değişimi ≤ Y°) olmadan dört kriterin hiçbiri deterministik test edilemez ve aynı video iki uygulama sürümünde farklı karar verebilir.
**Gerekli:** `task-criteria.md`'ye "Hareketsizlik" ortak tanımı **[U]** (ör. 1 s pencerede konum aralığı ≤ 3 cm, yönelim aralığı ≤ 5°) ve `spec_config.dart` sabiti.

**Z3 — G2 bitiş koşulu test başında tetiklenir; "net mesafe" iki türlü okunabiliyor** — G2 "Bitiş" satırı, MD-13
- 5.2'ye göre robot test öncesi "dengede ve hareketsiz" konumlandırılıyor. "Robot ≥ 3 s hareketsiz kalınca otomatik bitiş" yazıldığı gibi uygulanırsa test t = 3 s'de, robot hiç hareket etmeden biter (eldiven tepkisi + operatör gecikmesi 2–3 s'yi kolayca geçer). Koşul "**hareket başladıktan sonra** ≥ 3 s hareketsiz" olmalı; ayrıca G2 için zaman aşımı yok (G3: 60 s, G4: 180 s var).
- "Net kat edilen mesafe (başlangıç → son konum)": Öklid mesafesi mi, yoksa başlangıç yön ekseni üzerindeki izdüşüm mü? Yanal sapma 0,25 m'ye kadar serbest olduğundan sınırda fark büyük: izdüşüm 0,78 m + yanal 0,20 m → Öklid 0,805 m (Geçti) / izdüşüm (Kaldı).
**Gerekli:** Başlangıç "hareket başladı" olayı (Z2 eşiğiyle), bitiş "hareket başladıktan sonra ≥ 3 s hareketsiz", zaman aşımı [U] (öneri 60 s); mesafenin tanımı (öneri: Öklid; yön ve yanal sapma izdüşümle) açıkça yazılsın. MD-13 kabul kriterine "hareket başladıktan sonra" eklensin.

**Z4 — G3: Δ < 0 → Kaldı kuralı fiziksel olarak ters; yerleşme anı belirsiz** — G3 "Geçti" paragrafı, "Yerleşme anı" satırı, canvas `Gorev-Kriterleri` "0 ≤ Δ ≤ 5,0 s"
Yerleşme "≤ 0,10 m **ve 1 s hareketsiz**" olarak tanımlı. Gerçek bir dock'ta temas pedleri değdiği anda CHG/STAT yükselir; robotun "1 s hareketsiz" sayılması bundan sonra gelir. Yani **iyi çalışan bir robotta Δ doğal olarak negatiftir** ve kural onu "elle yerleştirildi şüphesi" ile Kaldı yapar — jüri (LED'e bakarak) Geçti der. Ek olarak "t_yerleşme" hareketsizlik penceresinin başı mı sonu mu, yazılmamış (1 s fark). Ayrıca G3 `charging=true` görülünce otomatik biter; o anda yerleşme henüz "tespit edilmemiş" olabilir → "yerleşme tespit edildi" şartı da düşer.
**Gerekli:** t_yerleşme = robot istasyon noktasına ≤ 0,10 m girdiği ilk an (hareketsizlik ayrı bir doğrulama, pencerenin başına tarihlenir); Δ < 0 ise robot şarj anında istasyon bölgesindeyse **Geçti**, raporda not; "elle yerleştirme şüphesi" ancak şarj anında robot bölgede değilse veya işaretçi yerleşme öncesi >1 s kaybolduysa. Otomatik bitiş, `charging=true` + yerleşme tespiti (veya 2 s bekleme) sonrasına alınsın.

**Z5 — G3/G4: 1 Hz telemetriyle 5,0 s sınırı ölçülemez** — G3 Δ satırı, G4 A5, protokol v0.1
`battery.charging` saniyede bir örnekleniyor; şarjın gerçek başlangıcı telefonda 0–1 s geç (artı ağ gecikmesi) görülür. Gerçek Δ = 4,3 s olan bir deneme uygulamada 5,2 s ölçülüp Kaldı olabilir; MD-10'daki "Δ = 5,0 / 5,1 s" sınır testi bu yüzden gerçek dünyada anlamsızlaşır. Kamera zamanı ile robot `t_ms` saati arasında eşleme de tanımlı değil.
**Gerekli (Sena / elektronik ekibi kararı):** (a) protokole `charging` değiştiği anda **anında** gönderilen bir olay mesajı ve robot `t_ms`'i ile telefon saatinin eşlemesi (ping/pong'dan RTT/2) eklensin — tercih edilen; ya da (b) şartname 5.2'deki "±2 s tolerans"ın süre ölçümlerine uygulandığı açıkça yazılıp karar "Δ_ölçülen ≤ 5 s + örnekleme payı" ile verilsin ve raporda belirtilsin. Hangisi seçilirse `docs/ekip-talepleri.md`'ye (E-maddesi) ve `spec_config.dart`'a işlenmeli.

**Z6 — "İstasyon noktası" ölçülebilir değil; tek düz işaretçi 45–90° dönüşte kaybolur** — G3 yerleşme, G4 A3/A4, G2 yön, S3 adım 3, `ekip-talepleri.md` M1/M2
- Robot işaretçisi (gövdede) ile istasyon işaretçisi (istasyonda) farklı yüzeylerde; robot yerleştiğinde iki işaretçi merkezi arasındaki uzaklık 0 değil, sabit bir ofsettir. "Robot istasyon noktasına ≤ 0,10 m" ancak "istasyon noktası" = **robot yerleşikken robot işaretçisinin konumu** olarak kalibrasyonda kaydedilirse ölçülebilir. S3 adım 3 yalnız "istasyon işaretçisi bulunur, konumu kaydedilir" diyor.
- A3 "yönelimde ≥ 45° değişim" ve G2 "başlangıç yönelimine göre yön" tek bir düz ArUco işaretçisinin pozundan çıkarılıyor. Düz işaretçi kameraya ~60–70°'den fazla açı yapınca algılanmaz; 90° dönüşte (Ö2'deki dönüş miktarı) işaretçi kaybolur, robot istasyona yöneldiğinde arkası kameraya dönebilir. Ayrıca M1, işaretçinin robotun **ileri** eksenine göre nasıl yerleştirileceğini (hangi kenar ileri) tanımlamıyor; yön işareti (İleri/Geri) bu olmadan hesaplanamaz.
**Gerekli:** (1) S3 adım 3 ve MD-7: "robotu istasyona yerleştirip yerleşik konumu kaydet" (ya da işaretçiler arası ofset ölçümü). (2) M1'e işaretçinin robot ileri eksenine göre yönü (ör. "işaretçinin üst kenarı yukarı, sağ kenarı robotun ileri yönü") eklensin. (3) Dönüş ölçümü için ya robotun iki/üç yüzüne işaretçi (ID 0, 2, 3 — farklı ID'ler, bilinen ofsetlerle) ya da telemetriye `yaw_deg` (isteğe bağlı) eklensin; A3 kaynağı buna göre güncellensin. Bu bir ekip anlaşması → Sena'ya.

**Z7 — O1 ve O3 karar kuralı değil ama [Ş] (= "kararı belirler") etiketli; canvas hepsini "biri sağlanmazsa Kaldı" gösteriyor** — `task-criteria.md` O1, O3; canvas `Gorev-Kriterleri` başlığı "Ortak kurallar · her görevde · biri sağlanmazsa sonuç Kaldı"; `S2b-GorevDetay` "ORTAK ŞARTLAR · biri bozulursa Kaldı · … Süre ±2 s"
- O1 (jüri kronometresine ±2 s) uygulamanın **kendisinin** ölçemeyeceği bir şey: jüri kronometresi uygulamaya girmiyor. Bu bir uygulama kalite gereksinimi (manuel testle doğrulanır), görev sonucu değil.
- O3 hem [Ş] hem "ortalama raporda [B]". Etiket tanımına göre [Ş] kararı belirler; doküman notu ise yalnız O2, O4, O5, O6'yı karar kuralı sayıyor. MD-10 "karar yalnız [Ş] ve [U]'dan çıkar" dediği için Developer O1/O3'ü karara katabilir.
- Canvas ve S2b, dokümandan farklı olarak O1'i (ve canvas O3'ü) Kaldı sebebi gibi gösteriyor; jüriye yanlış kural anlatır.
**Gerekli:** O1 → "uygulama gereksinimi (Ö4/5.2), karar dışı, manuel testle doğrulanır"; O3 → görev kararında [B] (Ö4-1 gereksinimi olarak MD-3'te test edilir). S2b ve kriter panosu metni dokümandaki "O2, O4, O5, O6" listesine çekilsin.

**Z8 — O2 (bağlantı kopması) görev sonucunu düşürüyor; etiket [Ş] yanlış ve tek mesaj gecikmesi Kaldı yaptırabilir** — `task-criteria.md` O2
Şartname 5.2 "bağlantı uygulama çalışırken 2 s'den fazla kopmamalı" der; bu **uygulama/haberleşme** gereksinimidir (Ö4-1), robotun görev başarısına ait değildir. Statik Denge'yi 30 s kusursuz yapan robot, Wi-Fi 2,1 s takıldı diye uygulamada Kaldı olur, jüri Geçti der → Ö4-3 alt testinde "uygulama doğru değerlendirmiyor" riski. 1 Hz'de tek bir geciken/atlanan mesaj zaten ~2,0 s boşluk üretir; ±50 ms titreşimle sınır aşılır.
**Gerekli:** O2'nin görev kararındaki rolü **[U]** olarak yeniden etiketlensin ve daraltılsın: kopma yalnız o aralıkta telemetriye **dayanan** bir kriteri belirsiz bırakıyorsa (ör. G3'te şarj başlangıcı, O4'te eğim) karar "Kaldı – ölçülemedi" olsun; kamera kriterlerine dayanan görevlerde kopma raporda **uyarı** olarak gösterilsin. Sınır davranışı (2,00 s = sağlandı, > 2,00 s = kopma) ve ölçüm yöntemi (telefon alım zamanları arası boşluk) yazılsın.

**Z9 — Belgeler arası tutarsızlıklar (ekran/backlog ↔ kriterler)**
1. `s2-dashboard.md` "Durumlar": kalibrasyonsuz başlatmaya "yalnız Statik Denge ve Şarj Etme için izin verilir". Oysa G1'in "≤ 0,15 m uzaklaşma" kriteri kamera ölçeğine, G3 ise ("Ön koşul") istasyon konumunun kalibrasyonda tanımlanmasına bağlı. Bu iki görev kalibrasyonsuz **değerlendirilemez**. Doğrusu: kalibrasyonsuz başlatma hiçbir görevde karar üretmemeli (ya da G1'de uzaklaşma "ölçülemedi" → Kaldı/Geçersiz).
2. MD-5 kabul kriterlerinde G2 için **beklenen yön (İleri/Geri) seçimi** ve S2b kriter ekranı yok; G2 kararı bu seçime dayanıyor. MD-5'e eklensin.
3. MD-13 yalnız G1/G2/G3 bitişlerini sayıyor; G4 ("şarj başlayınca", 180 s) ve G3 60 s zaman aşımı yok. Zaman aşımlarının sonucu (Kaldı mı, "Testi Bitir" beklenir mi) dokümanda da yazılı değil.
4. `docs/status.md` "[U] eşikleri Sena onayladı" diyor; `task-criteria.md` başlığı "Taslak – Sena onayı bekliyor". Biri güncellenmeli.

---

## Öneriler

**Ö1 — G1 "≤ 0,15 m yerinde" [U] sıkı; jüri Geçti derken Kaldı riski.** Şartname yalnız "30 s dengede kalmak" diyor; düzgün dengelenen robotlar da 30 s'de 10–20 cm kayabilir (özellikle yük taşırken). Öneri: eşik 0,30 m veya kriter [B] + uyarı. Karar Sena'nın.
**Ö2 — G2 yanal sapma ≤ 0,25 m [U]**: şartnamede karşılığı yok; eldivenle 1 m sürüşte 14°'lik bir yön hatası sınırı aşar. [B] yapılması ya da 0,40 m'ye çıkarılması önerilir; Ö1-2 "yaklaşık 1 m ileri gidip 3 s durma" dışında şart koymaz.
**Ö3 — G3 eğim ≤ 15° [U]**: 4.3 "dock'a dayanabilir … stabil hale geldikten sonra motorlar durdurulmalıdır" diyor; dayanan ve motorları duran robot 15°'den fazla eğik olabilir. Yerleşmeden sonra O4 (düşme, 45°) da `state=charging` iken askıya alınmalı. 15° → [B] önerilir.
**Ö4 — Yük durumu "kullanıcı beyanı" ve Ö4-3 riski: orta–yüksek.** 5.2 "taşınan eşyanın durumu" metriğini açıkça **otomatik** değerlendirme girdisi olarak sayıyor; 5.2 tablosunda Bütünleşik Görev'in **tek** başarı metriği "ilaç kutusunun başarılı biçimde taşınması". G4 kararının şartnamedeki asıl metriği elle girilirse jüri Ö4-3'ü ("otomatik değerlendirilir") G4 için kabul etmeyebilir; ayrıca "Kutu robotta" beyanı Ö4-4'ün ruhuna ("elle geçti yapılamaz") yakın düşer, çünkü yanlış beyan Kaldı'yı Geçti'ye çevirebilir. Şu an S5'teki asimetri yok: beyan her iki yönde kararı etkiliyor. Öneriler (Sena kararı; D2 cevabı beklenirken): (a) kutuya üçüncü bir ArUco işaretçisi (ID 2) — kutu monte edilemiyor ama üzerine etiket yapıştırılabilir; kutu işaretçisinin robot işaretçisine göre konumu > X cm değişir ya da zemin seviyesine inerse "Kutu düştü" otomatik; kullanıcı beyanı yalnız **onay/çelişki** kaydı olur; (b) en azından S5'e test başı/sonu video karesi gösterilip rapora eklensin ve beyan "Kutu düştü" yönünde tek taraflı geçerli olsun (otomatik kanıt "robotta" demiyorsa Geçti verilmesin). `ekip-talepleri.md` M3 ("işaretçi kutunun üstüne değil") (a) ile çelişmez, ayrı işaretçidir.
**Ö5 — Zaman aşımları [U] olarak etiketlensin ve uzatılsın**: G3 60 s, G4 180 s etiketsiz. Ö5'te süre sınırı yok; eldivenle sürüş + otonom yerleşme 3 dakikayı geçebilir. G4 için 300 s ve MD-6'daki "3 dakikalık kayıt" kabul kriteri buna göre (≥ 5 dk) güncellensin.
**Ö6 — G1 otomatik bitiş 30,0 s'de**: uygulama başlangıcı ile jüri kronometresi arasında ±2 s fark olabilir; robot uygulama saatiyle 30,5 s'de (jüri saatiyle 29,5 s'de) düşerse uygulama Geçti, jüri Kaldı der. Kayıt 30 + 2 s sürsün, karar ≥ 30 s'den verilsin, düşme 32 s'ye kadar rapora not olarak yazılsın.
**Ö7 — O4 düşme kuralı gevşek**: |eğim| < 45° ve `state ≠ fallen` "iki teker dışı parçanın zemine teması"nı (şartname 7) yakalamaz; ör. 25°'de bir çıkıntıya yaslanan robot Geçti alır. Kamera ile işaretçi yüksekliğinin ani düşüşü ek sinyal olabilir; en azından raporda "temas jüri tarafından değerlendirilir" notu.
**Ö8 — O6 döngüsel**: mühür, kararı da içeren kaydın sonucu; "mühürlenemezse Kaldı" yerine "kayıt üretilemedi → test geçersiz, sonuç yok" daha doğru.
**Ö9 — G3 başlangıç bölgesi**: Ö3-1 robotun 30 cm / 90° yaklaşma bölgesinden başlamasını şart koşuyor; istasyon işaretçisi varken uygulama bunu [B] olarak doğrulayıp raporlayabilir (jüriye kanıt).
**Ö10 — G3 "pil düzey bilgisi"**: 5.2 şarj durumunu kamera + eğim + **pil düzeyi** ile ölçmeyi söylüyor; `charging` bayrağı gelmezse (ekip-talepleri soru 3) yedek kural olarak pil yüzdesi/voltaj artışı [B] raporlanabilir.
**Ö11 — Ö1-3 "1 m geri dönüp 3 s durma"** iki türlü okunabilir ("geri yönde gitmek" / "başlangıca geri dönmek"). Kriterler birinci yorumu seçmiş; D-listesine (`ekip-talepleri.md` danışman bölümü) soru olarak eklenmesi önerilir.
**Ö12 — `spec_config.dart`'ta eksik sabitler** (MD-10'da eklenecek; şimdi kod hatası değil): G1 uzaklaşma 0,15 m; G2 yanal sapma 0,25 m, durma 3 s, zaman aşımı; G3 yerleşme yarıçapı 0,10 m, yerleşme hareketsizlik 1 s, eğim 15°, zaman aşımı 60 s; G4 başlangıç dengesi 5 s (MD-1 incelemesi Ö8), hedefte bekleme 5 s (Z1), A2 0,80 m (`minDistanceM` ile aynı mı, ayrı mı — ayrı [U] sabiti önerilir), A3 45°, zaman aşımı 180 s; O4 düşme 45°; hareketsizlik eşikleri (Z2); kalibrasyon doğrulama bandı 0,95–1,05 m (S3); işaretçi kaybı 1 s (MD-8/S4); hareket sınıflandırma gecikmesi 0,5 s (MD-9). `tiltWarningDeg` (10°) ile G3 15° ve O4 45° karışmasın diye isimler görev önekli olsun.
**Ö13 — MD-7'de kamera iç parametreleri**: ArUco poz kestirimi kamera matrisine ihtiyaç duyar; MD-7 yalnız işaretçi boyutunu ve 1 m doğrulamayı içeriyor. Cihaz FOV'undan yaklaşık matris ya da tek seferlik satranç tahtası kalibrasyonu kabul kriteri olarak eklenmeli (MD-8'in ±5 cm hedefi buna bağlı).

## Tasarım (canvas) bulguları

| # | Ekran | Bulgu | Tür |
|---|---|---|---|
| T1 | S2b, Görev Kriterleri panosu | Ortak kurallar "biri bozulursa Kaldı" altında O1 (Süre ±2 s) / O3 → bkz. Z7 | Zorunlu (Z7'nin parçası) |
| T2 | S2, S2b, S7 | Dokunma alanı < 48 dp: S2 İleri/Geri çipleri (~36 dp), S2 "Geçme kriterleri ›" bağlantısı (~29 dp), S2b geri butonu (44 dp), S2b görev sekmeleri (~34 dp), S7 filtre çipleri (36 dp). Token: "Dokunma alanı ≥ 48 dp". Uygulamada `minimumSize`/`MaterialTapTargetSize.padded` ile kapatılabilir; ekran tariflerine not düşülsün. | Öneri (uygulamada zorunlu) |
| T3 | S4 | Sayaç 52 px (token display 56 sp); "Testi Bitir" 60 dp (token ana eylem 64 dp); S2b başlat butonu 60 dp. S2 pil/eğim 32 px (token metric 36 sp). | Öneri |
| T4 | S2 | `s2-dashboard.md` "yarım daire ibre (−30°…+30°)" diyor, canvas yatay çubuk. Çubuğun izi (#D5DAE1, #9BC3EA) beyaz zeminde 1,4:1 / 1,8:1 — WCAG 1.4.11 grafik öğe 3:1'in altında (ibre noktası #0B5CAD 6,7:1, değer metin olarak da var; engelleyici değil). | Öneri |
| T5 | S2 ↔ S2b | Bağlantı metni: `s2-dashboard.md` "Tüm kriterler ›", canvas ve `s2b` "Geçme kriterleri ›". | Öneri |
| T6 | S4 | G2 için 4 kriterin 4'ü de canlı satırda (Yön, Net mesafe, Yanal sapma, Durma) — kapsama tam. Ortak kurallardan O2/O4 yalnız durum satırında (Bağlı/Eğim) var; ihlal anında satır kırmızıya dönmüyor. "Kopma / düşme" canlı satırı ya da şerit + kriter ikonunda ✕ önerilir. | Öneri |
| T7 | S6 | G2 raporu tüm [Ş]/[U] satırlarını ve O2, O4, O5'i içeriyor; O6 mühür kutusunda. Eksik: Kaldı varyantı (ihlal satırı üstte, kırmızı) ve **G4 raporu** (A1–A6 adım zamanları, MD-10 kabul kriteri) canvas'ta yok — en karmaşık rapor çizilmemiş. | Öneri |
| T8 | S6 | Örnek veri tutarsız: "ort. hız 0,10 m/s" — 1,04 m / 12,4 s = 0,08; hareket süresiyle (7,8 s) 0,13. Ortalama hızın tanımı (toplam süre mi, hareket süresi mi) dokümanda da yok. | Öneri |
| T9 | Kontrast | Metin renk çiftleri token'a uygun: en düşük #1E7B3A / #EEF7F0 4,86:1; #A15C00 / beyaz 5,19:1; #5B6470 / #F2F4F7 5,44:1; koyu temada #9AA3AE / #1C1F24 6,47:1. ✓ | — |
| T10 | Etiketler | İkonlar `aria-hidden`, eğim/mesafe grafikleri `role="img"` + `aria-label` ✓; durumlar ikon + metinle veriliyor ✓. S4 ✓/… işaretleri metin karakteri, uygulamada `Semantics(label: "sağlandı/bekleniyor/ihlal")` verilmeli. | Öneri |
| T11 | Sayılar | Canvas'taki eşikler `task-criteria.md` ile aynı (0,15; 0,80–1,20; 0,25; ≥ 3 s; 0,10; 15°; Δ ≤ 5; ≥ 5 s; ≥ 0,80; ≥ 45°; 60/180 s). Tek fark: pano G3 Δ'yı "0 ≤ Δ ≤ 5,0 s" yazıyor (dokümandaki Δ < 0 → Kaldı kuralının görsel hali; Z4 ile birlikte değişmeli). ✓ | — |

## Kontrol listesi
| # | Soru | Sonuç |
|---|---|---|
| 1 | [Ş] etiketi şartnamede var mı? | Çoğu ✓. Hatalı: O1 (ölçülemez, karar dışı), O3 ([Ş]+[B]), O2 (gereksinim şartnamede var ama görev kararına uygulanması uygulama seçimi → [U]). G2 "≥ 3 s durma" [Ş] ✓ (Ö1-2/3). G4 A1 [Ş] yalnız 5.3'te; Ö5 farklı sıra (Z1). |
| 2 | Şartname isteri eksik/yanlış mı? | Ö5 hedefte 5 s bekleme eksik (Z1); 5.2 "pil düzeyi" G3'te yalnız [B] (Ö10); Ö3-1 başlangıç bölgesi ölçülmüyor (Ö9). |
| 3 | [U] eşikleri riskli mi? | Evet: G3 Δ<0 (Z4), O2 (Z8), G1 0,15 m (Ö1), G2 0,25 m (Ö2), G3 15° (Ö3), G4 180 s (Ö5). Hepsi uygulamanın jüriden **daha sıkı** olduğu yönde. |
| 4 | Kaynaktan ölçülebilir mi? | Hareketsizlik (Z2), istasyon noktası ve dönüş (Z6), 1 Hz şarj anı (Z5), O1 (Z7) değil/yetersiz. |
| 5 | Başlangıç/bitiş açık mı? | G2 bitişi (Z3), G3 bitiş–yerleşme sırası (Z4), zaman aşımlarının sonucu (Z9-3) belirsiz. |
| 6 | Yük beyanı Ö4-3'ü riske atar mı? | Evet, özellikle G4'te (Ö4). |

---

# v2 yeniden inceleme

- **İnceleyen:** Reviewer (yazarlardan ayrı alt ajan), 23.11.2026
- **İncelenen:** `main` @ `b39492d` — `docs/task-criteria.md` v2, `docs/protocol.md` v0.2, `docs/backlog.md` (MD-5, MD-6, MD-7, MD-8, MD-10, MD-13, MD-16), `docs/ekip-talepleri.md`, `docs/spec-summary.md`, `docs/design/flow.md`, `docs/design/screens/*.md`, tasarım canvas'ı Rev 4 (`*.dc.html`)
- **Referans:** Şartname PDF v14 — 4.3, 5.2, 5.3, 7, 8 (Ö2, Ö3, Ö5). Bağlayıcı Sena kararları: kutu otomatik (ID 2), yön açısı telemetriden, şarj anı olay mesajıyla, sıkı eşikler yalnız bilgi.
- **Karar:** **Düzeltme gerekli** — Z1–Z9'un 4'ü kapandı, 5'i kısmen; v2'de **8 yeni zorunlu bulgu** (Y1–Y8). Y1–Y5, "jüri Geçti derken uygulama Kaldı demez" ilkesini doğrudan ihlal eden somut senaryolardır. Kod etkilenmiyor (MD-10 başlamadı); hepsi `docs/task-criteria.md` ve ekran dokümanlarında düzeltilebilir.
- Test senaryoları v2'ye göre yeniden yazıldı: `docs/test-plans/task-criteria-scenarios.md` (⚠ Y<n> işaretli satırlar bulguya bağlı).

## Z1–Z9 durumu

| # | Durum | Kanıt | Kalan |
|---|---|---|---|
| Z1 Ö5 hedefte 5 s | **Kapandı** | `task-criteria.md` G4 A4 "≥ 5,0 s [Ş]", A1 [B]; `spec-summary.md` Ö5 sırası düzeltildi; `ekip-talepleri.md` D4 | A4'ün tanımı ve A3 sırası yeni sorun üretti → Y1, Y2 |
| Z2 Hareketsizlik | **Kısmen** | T1 (1,0 s · 0,03 m · 5°), MD-8 | Yön aralığı 1 Hz `yaw_deg`'e bağlı, pencere tarihi yok → Y6 |
| Z3 G2 bitiş, mesafe | **Kapandı** | G2 "Biter" (T2 sonrası ≥ 3 s, 60 s → Kaldı), T3 Öklid, T4; MD-13 | Ara durakta erken bitiş → Y3 |
| Z4 G3 Δ < 0, yerleşme anı | **Kısmen** | T7 "ilk kez ≤ 0,10 m", Δ < 0 paragrafı, bitiş "olay + varış" | Δ < 0 kuralı [U] "şarj anında ≤ 0,10 m" ile çelişiyor; ilk giriş anı erken → Y4 |
| Z5 1 Hz şarj anı | **Kapandı** (belge tarafı) | T8, protokol v0.2 `event` + `pong.robot_t_ms`, E7, MD-16 | Elektronik ekibinin onayı bekleniyor; olay kaybı yedeği yok → Öneri V1 |
| Z6 İstasyon noktası, dönüş | **Kısmen** | T5 (`yaw_deg`), T6, M5, MD-7 yeni satır | `s3-calibration.md` ve S3 canvas'ı yerleşik konum adımı içermiyor; MD-7'de eski "istasyon konumu kaydedilir" satırı duruyor; işaretçi yan dönünce konum ölçümü → Y7, Y8 |
| Z7 O1/O3 etiketleri | **Kısmen** | Yeni O5 [B], O6 karar dışı; canvas `Gorev-Kriterleri` ve `S2b` ortak şartları doğru (O1–O3) | `s2b-task-criteria.md` madde 5 hâlâ "kopma ≤ 2 s … kullanıcı beyanı … süre ±2 s" → Y8 |
| Z8 Kopma kararı | **Kısmen** | O4 [B] + "ölçülemedi" | Sınır davranışı (2,00 s), ölçüm yöntemi ve hangi boşluğun "engellediği" yazılmamış → Y7 |
| Z9 Belge tutarlılığı | **Kısmen** | MD-5 (yön seçimi, S2b, kalibrasyonsuz yalnız G1), MD-13 tablo, `status.md` ✓ | `s2-dashboard.md` görev alt satırları v1'de kaldı → Y8 |

## Yeni zorunlu bulgular

**Y1 — G4: A3 sırası Ö5'le çelişiyor; A2/A3 [U] puanlanan Ö5'te yok** — `task-criteria.md` G4 tablosu ve "Geçti" satırı; canvas `Gorev-Kriterleri` G4, `S2-Panel` Bütünleşik alt satırı
v2, A1'i "yalnız 5.3'te var, puanlanan Ö5'te yok" gerekçesiyle [B] yaptı; aynı gerekçe A2 (≥ 0,80 m, 5.3 "yaklaşık 1 m") ve A3 (≥ 45°, 5.3 "yön değiştirir") için de geçerli ama ikisi karar kuralı olarak kaldı. Ö5 metni: "hedef noktaya gider → kutuyu düşürmeden 5 s bekler → şarj istasyonuna **yönelir**". Doğal bir Ö5 denemesinde dönüş beklemeden **sonra** gelir; kural ise "A2, A3 ikisi de A4'ten önce" diyor → jüri Geçti, uygulama "sıra bozuk" Kaldı (senaryo G4-1). Hedef 0,7 m'deyse ya da istasyon düz ilerideyse A2/A3 de Kaldı üretir. Bu, Sena'nın "sıkı eşikler yalnız bilgi" kararına da aykırı.
**Gerekli:** A2 ve A3 → [B] (adım zamanları raporda); sıra kuralı yalnız "hareket başladı (T2) → A4 → A5". Alternatif tutulacaksa (ör. A3'ün A5'ten önce herhangi bir anda olması) Sena'ya şartname yorumu olarak sorulsun.

**Y2 — G4 A4 "A2'den sonra ilk hareketsiz aralık" eldiven ara duraklarında Kaldı üretir** — G4 A4
Ö2'ye göre her ileri komutu ~0,5 m hareket; 1 m için iki komut ve aradaki 1–3 s duraklama olağan. "İlk hareketsiz aralık" 2 s olursa A4 ✕ (G4-7). Tersine, istasyonda şarj olurken geçen hareketsizlik de A4'ü sağlayabilir (G4-8).
**Gerekli:** A4 = "hareket başladıktan sonra ve istasyona varıştan (A5 yaklaşması) önce, kutu robottayken **herhangi bir** ≥ 5,0 s hareketsiz aralık".

**Y3 — G2 otomatik bitiş ara durakta tetikleniyor** — G2 "Biter", MD-13, `s4`/`s2b` bitiş metni
Aynı nedenle (Ö2: komut başına ~0,5 m) operatör ikinci komutu 3 s'den geç verirse test 0,5 m'de biter → mesafe ✕, jüri (robot 1 m'de durunca) Geçti der. Eski senaryo G2-15 bunu "PO'ya sorulmalı" diye işaretlemişti; v2'de karşılığı yok.
**Gerekli:** Otomatik bitiş yalnız "T2 sonrası ≥ 3 s hareketsiz **ve** mesafe ≥ 0,80 m" (ya da > 1,20 m — artık geçemez) olduğunda; aksi halde test sürer (Testi Bitir / 60 s). Durma kriteri son duraktan ölçülür. MD-13'e kabul kriteri olarak eklensin.

**Y4 — G3: Δ < 0 kuralı [U] kriteriyle mantıksal çelişkide; T7 (ilk giriş) yavaş hizalanmada erken** — G3 tablosu, "Geçti" paragrafı, T7
- T7 = "**ilk kez** ≤ 0,10 m" olduğundan Δ < 0 iken robot t_şarj anında tanım gereği > 0,10 m uzaktadır; bu durumda "[U] şarj başladığında ≤ 0,10 m" **her zaman ✕** olur ve paragraftaki "Δ negatifse … Geçti" hiçbir zaman gerçekleşmez (G3-5).
- 4.3: robot "yönünü ve hızını ayarlayarak … hizalamayı gerçekleştirmeli"; şart "doğru konuma geldiğinde 5 s". 0,10 m'ye girdikten sonra 2 cm/s ile hizalanan robot 5 s sonra yerine oturur, şarj 0,5 s sonra başlar: jüri Geçti, uygulama Δ = 6 s Kaldı (G3-6).
**Gerekli:** t_varış = robotun istasyon noktasına ≤ 0,10 m içinde **durduğu an** (T1 hareketsizliğinin başlangıcı) ya da şarj öncesi son giriş; "istasyonda" kontrolü "t_şarj'dan sonraki 2 s içinde ≤ 0,10 m'de durdu" olsun; otomatik bitiş "olay + varış + 2 s". MD-13 G3 satırı buna göre.

**Y5 — G1: 32 s'lik uzatma ile O1 çelişiyor** — G1 "Biter" ve "Geçti"
Robot 31 s'de düşerse "düşmeden geçen süre" 31 ≥ 30 ✓ ama O1 "robot düşmedi" testin tamamına uygulandığı için ✕ → Kaldı; uzatmanın amacı (kronometre farkında jüri lehine pay) tersine döner. Eski Ö6 önerisi "30–32 s düşme rapora not" idi; v2'de bu kısım yok.
**Gerekli:** G1'de O1 yalnız [0; 30,0 s] aralığında karar; 30–32 s düşmesi [B] not (G1-3, G1-4).

**Y6 — T1 deterministik değil: 1 Hz `yaw_deg` ve pencere tarihi** — T1
1,0 s pencerede 0, 1 ya da 2 yaw örneği bulunur; tek örnekte aralık daima 0° → koşul fiilen yalnız örnek zamanlamasına bağlı. Telemetri 2 s kesilirse G2 "durma" ve A4 O4 gereği "ölçülemedi → Kaldı" olur (kamera görürken). Ayrıca "≥ 3 s hareketsiz" pencerenin başından mı sonundan mı sayılıyor yazılmamış (3 s ile 4 s fark; S6 örneğinde "Durma 3,4 s" ile otomatik bitiş 3 s de bu yüzden tutarsız).
**Gerekli:** T1 yön aralığı kameradan (işaretçinin görüntü düzlemi açısı) ölçülsün, `yaw_deg` yalnız işaretçi yokken yedek; hareketsizlik süresi hareketsizliğin başladığı andan (pencere başı) sayılsın.

**Y7 — "Ölçülemedi" sınırları tanımsız (kamera kaybı, telemetri boşluğu, T9 zemin)** — O4, T9, "Kutu belirsizse"
- O4 yalnız telemetriyi kapsıyor; kameraya dayanan [Ş] kriterlerinde (G2 durma/mesafe, A4, T7) işaretçi yan döndüğü ya da kapandığı için görünmezse ne olacağı yok. Tek düz işaretçi 60–90°'de kaybolur (Z6); Ö5'te robot istasyona dönerken ve yerleşikken kameraya yan/arka dönebilir.
- Z8'in istediği sınır (2,00 s = kopma değil, > 2,00 s kopma; ölçüm: telefon alım zamanları arası) yazılmadı; "engellediyse" ölçütü kritere göre belirsiz. G1'de 2,5 s telemetri boşluğu, kamera robotu dik görürken bile "düşme ölçülemedi → Kaldı" verebilir.
- T9 "kutu işaretçisi **zemin seviyesinde**": zemin düzlemi kalibrasyonda tanımlanmıyor.
**Gerekli:** Ortak "ölçülemedi" tablosu: telemetri boşluğu > 2,00 s **ve** kamera yedeği yok (T10 için işaretçi yüksekliği/görünürlüğü); işaretçi kaybı > X s (öneri 1 s, MD-8 ile aynı) olan aralıkta kamera kriteri ölçülemedi. "Zemin seviyesi" sayısal tanımlansın (ör. kutu işaretçisi robot işaretçisine göre ≥ Y m aşağıda ya da kalibrasyonda kaydedilen zemin yüksekliğine ≤ Z m). Kalibrasyonda robot istasyonda yerleşikken işaretçinin görünür olduğu doğrulansın (T6'nın ön koşulu).

**Y8 — Belgeler arası tutarsızlıklar (v1'de kalan metinler)**
1. `s2-dashboard.md` madde 4: Statik Denge "≤ 0,15 m yerinde", Yönlendirme "sapma ≤ 0,25 m", Bütünleşik "5 s denge → … → yerleşme"; bağlantı metni "Tüm kriterler ›" (canvas ve S2b: "Geçme kriterleri ›"). Canvas doğru, md eski.
2. `s2b-task-criteria.md` madde 4–5: "A1…A6", "bağlantı kopması ≤ 2 s, kutu robotta (kullanıcı beyanı), süre ±2 s". v2: O1–O3, kutu otomatik, kopma ve süre karar dışı.
3. `s3-calibration.md` adım 3 ve S3 canvas: yalnız "istasyon işaretçisi bulunur, konumu kaydedilir"; T6 (robot istasyona yerleşikken robot işaretçisinin konumu) adımı yok. MD-7'de eski satır yeni T6 satırıyla birlikte duruyor (iki farklı "istasyon konumu").
4. `ekip-talepleri.md` M3 "İşaretçi kutunun üstüne değil, gövdeye yapıştırılmalı" — M4 (kutuya ID 2) ile mekanik ekip için çelişkili okunur; M3 "robot işaretçisi (ID 0) kutunun altında kalmamalı" gibi yeniden yazılsın. D1 örneği "yanal sapma ≤ 0,25 m" artık [B]. Elektronik "cevap beklenen sorular" protokoldeki 5 (yaw kayması) ve 6 (CHG/STAT kesmesi) sorularını içermiyor.

## Öneriler

- **V1 — Şarj olayı kaybında yedek (G3-10):** WebSocket kopması sırasında olay kaybolabilir ya da robot v0.1 olabilir. Telemetrideki son `charging=false` ve ilk `charging=true` örneklerinin `t_ms`'i t_şarj'ı bir aralıkta sınırlar; aralığın üst ucu bile Δ ≤ 5 s veriyorsa Geçti, alt ucu bile > 5 s ise Kaldı, yalnız aralık eşiği kesiyorsa "ölçülemedi". Ayrıca protokolde `event.seq` telemetriyle aynı sayacı mı kullanıyor yazılmalı (aynıysa telemetride sahte "kayıp mesaj" görünür); `hello` örneği hâlâ `"proto": "0.1"`, uygulama v0.2 desteğini buradan kontrol etmeli.
- **V2 — T2 0,05 m:** Dengeleyen robotun yerinde salınımı 3–5 cm olabilir; T2 yanlış tetiklenip G2'de erken bitişe yol açabilir. 0,10 m ya da "T1 dışında ve ≥ 0,05 m, 0,5 s boyunca" önerilir.
- **V3 — T9 göreli kayma 0,10 m karar kuralı:** Şartname 7 "kutu **düşerse**" der; geniş bir taşıyıcı içinde 11 cm kayan kutu düşmemiştir. Göreli kayma [B] uyarı, karar yalnız "robottan ayrıldı / zeminde". O2-7 (otomatik "düştü" kanıtı ile beyan çelişkisi) kuralı yazılsın: otomatik kanıt beyandan önce gelir.
- **V4 — S2b canvas:** "Zaman aşımı 60 s" "kararı etkilemez" cümlesinin içinde; zaman aşımı Kaldı ürettiği için ayrı satırda gösterilmeli.
- **V5 — S6:** Kaldı varyantı ve G4 raporu (adım zamanları) hâlâ çizilmemiş (eski T7). Örnek veri: "Durma 3,4 s" ile otomatik bitiş kuralı (3 s) tutarsız; ortalama hızın tanımı (hareket süresi mi) `task-criteria.md`'ye yazılsın.
- **V6 — S4:** Düşme/kopma canlı ihlali yalnız durum satırında (eski T6); G1/G3/G4 varyantları çizilmemiş (md'de tarifli, yeterli).
- **V7 — Ö7 ve Ö8 (önceki):** O1 temas/destek yakalamıyor (rapora "temas jüri tarafından değerlendirilir" notu); O3 mühür hatasında "Kaldı" değil "kayıt üretilemedi" (test planı O3-1 buna göre yazıldı).
- **V8 — D3:** "Geri dönüp" başlangıca dönüş olarak yorumlanırsa T3 (Öklid) ≈ 0 → Kaldı. D3 cevabı gelene kadar G2-Geri kararı riskli; cevap gelmezse raporda yorum belirtilsin.
- **V9 — Backlog durumu:** `flow.md` Rev 4'ün Sena onayı beklediğini söylüyor; MD-5…MD-14 "Tasarlandı". Rev 4 onaylanınca durum geçerli; o zamana kadar Y8 düzeltmeleri tasarımcıya.
- **V10 — S1:** "Gelişmiş ayarlar" (13 px metin) dokunulabilir olacaksa 48 dp alan verilmeli.

## Tasarım (canvas Rev 4) kontrolü

| Konu | Sonuç |
|---|---|
| Sayılar / etiketler | `Gorev-Kriterleri`, `S2-Panel`, `S2b`, `S4`, `S6` v2 ile aynı (30,0 s · 32 s; 0,80–1,20 m; ≥ 3 s; 60 s; Δ ≤ 5,0; 0,10 m; ≥ 0,80 m; ≥ 45°; ≥ 5,0 s; 300 s; 45°; T1 3 cm/5°; T2 5 cm). Eski T11 (0 ≤ Δ) giderildi ✓. Sorunlar şartname yorumundan (Y1, Y4), canvas çiziminden değil. |
| Dokunma alanları ≥ 48 dp | ✓ S2 İleri/Geri çipleri, "Geçme kriterleri ›", "Kalibre et", Geçmiş ikonu (48); S2b geri (48), sekmeler (48); S7 geri ve filtre çipleri (48), satırlar ~64; S5 kart butonları 120, Geri/Onayla 52; S6 56; ana eylemler 64. Radyo girdileri 22 px ama tüm kart `label` olduğundan dokunma alanı kart. Eski T2 kapandı. Yalnız V10. |
| S4 kapsama (G2) | 3/3 [Ş] kriteri canlı satırda (Yön, Net mesafe, Durma) ✓; kutu ve bağlantı durum satırında; düşme yalnız eğim değeri (V6). |
| S6 kapsama (G2) | Yön, Mesafe, Durma [Ş] ✓; O1 Düşmedi, O2 Kutu ✓; O3 mühür kutusunda ✓; [B]: yanal sapma, süre/hız, bağlantı ✓. Eksik: Kaldı ve G4 varyantı (V5). |
| S3 | v2'ye uyarlanmamış (Y8-3). |

---

# v2.1 kontrol

- **İnceleyen:** Reviewer (yazarlardan ayrı alt ajan), 23.11.2026
- **İncelenen:** `main` @ `b10e742` — `docs/task-criteria.md` v2.1, `docs/protocol.md`, `docs/backlog.md` (MD-5…MD-16), `docs/ekip-talepleri.md`, `docs/design/screens/*.md`, `docs/spec-summary.md`, canvas (`*.dc.html`, Rev 5)
- **Karar:** **Düzeltme gerekli** — Y1, Y2, Y3, Y5, Y6, Y7 kapandı; Y4 ve Y8 kısmen. Bir yeni zorunlu bulgu (N1, Y4'ün devamı). Kalan işler küçük ve yalnız belgede; kod etkilenmiyor.
- Test senaryoları v2.1'e göre güncellendi: kapanan satırlar "✓ v2.1", açık olan "⚠ N1" (`docs/test-plans/task-criteria-scenarios.md`).

## Durum tablosu

| # | Durum | Kanıt (v2.1) | Kalan |
|---|---|---|---|
| Y1 G4 sıra, A2/A3 | **Kapandı** | A1–A3 [B]; "Geçti: T2 → A4 → A5"; MD-10 satır 159; canvas `Gorev-Kriterleri` G4 | `s4-live-test.md` satır 13 "G4: A2…A5" → Y8 |
| Y2 A4 aralığı | **Kapandı** | A4 "T2 sonrası, T7 öncesi herhangi bir ≥ 5,0 s aralık, kutu robotta" | – |
| Y3 G2 ara durak | **Kapandı** | G2 "Otomatik bitiş … mesafe ≥ 0,80 m iken"; MD-13 satır 195, 197; canvas S2b | – |
| Y4 G3 Δ < 0, varış anı | **Kısmen** | Δ < 0 çelişkisi kalktı ("şarj anında ≤ 0,20 m"); T7 = durmanın başı | Yavaş hizalanmada T7 hâlâ erken (G3-6 değişmedi) → **N1** |
| Y5 G1 32 s | **Kapandı** | Ölçüm 0–30,0 s; O1 "görevin ölçüm aralığı içinde"; 30–32 s [B] | – |
| Y6 T1 | **Kapandı** | T1 yalnız kamera, "t'de biten pencere", başlangıç = ilk pencerenin başı; S6 örneği "Durma 3,0 s" | Eşik gerçek robotla doğrulanmalı → Öneri W1 |
| Y7 Ölçülemedi | **Kapandı** | T11 "> 2,00 s, telefon alım anı", T12 "> 1,0 s", O4 "başka kaynaktan belirlenemiyorsa"; T10 kamera yedeği; T9 "> 0,20 m ayrılma" (zemin kuralı kalktı); S3 adım 3(b) | – |
| Y8 Belge tutarlılığı | **Kısmen** | Y8-2, Y8-3, Y8-4 kapandı (S2b ortak şartlar, S3 md + canvas, MD-7 tek satır, M3, D1, soru 5–6); S2 alt satırları düzeldi | 4 kalıntı, aşağıda |
| Z2 Hareketsizlik | **Kapandı** | Y6 ile | – |
| Z4 G3 Δ < 0, yerleşme anı | **Kısmen** | Δ < 0 kapandı | Yerleşme anı → N1 |
| Z6 İstasyon noktası | **Kapandı** | T6; `s3-calibration.md` adım 3; canvas S3 "İstasyon noktası kaydedildi (robot istasyondayken)"; MD-7 | – |
| Z7 O1/O3 etiketleri | **Kapandı** | `s2b-task-criteria.md` madde 5; canvas S2b | – |
| Z8 Kopma kararı | **Kapandı** | T11, O4 | – |
| Z9 Belge tutarlılığı | **Kısmen** | `s2-dashboard.md` görev alt satırları v2.1 | Bağlantı metni → Y8 kalıntı 1 |

**Y8 kalıntıları** (doğrudan çelişki, küçük metin düzeltmesi):
1. `docs/design/screens/s2-dashboard.md:12` "Tüm kriterler ›" ↔ `s2b-task-criteria.md:6`, `flow.md:10`, canvas S2: "Geçme kriterleri ›".
2. `docs/design/screens/s2b-task-criteria.md:14` zaman aşımı sabit "60 s" ↔ `task-criteria.md` tablo (G1 yok, G4 300 s). Seçili görevin değeri `spec_config`'ten okunmalı.
3. `docs/design/screens/s4-live-test.md:13` "G4: A2…A5 adım listesi" ↔ aynı dosya satır 15 ("yalnız [Ş]/[U]") ve G4 (A2, A3 [B]). Olmalı: "T2 (hareket başladı) → A4 → A5".
4. `docs/backlog.md:157` (MD-10) "Telemetri kopması bir [Ş] kriterinin…" ↔ O4 (T11 **ya da** T12, [Ş]/[U], başka kaynak yoksa). Kabul kriteri O4'ün tam metnine bağlanmalı.

## Yeni zorunlu bulgu

**N1 — G3/G4 A5: T7 (varış) yavaş hizalanmada ve yaklaşma durağında hâlâ erken; yarıçap 0,10 m ↔ 0,20 m tutarsız** — `task-criteria.md` T7 (satır 29), G3 tablo/Geçti (satır 88–94)
- **Yavaş hizalanma (Y4'ün G3-6 örneği çözülmedi):** T1 "1 s'de ≤ 0,03 m" olduğundan 2 cm/s (≤ 2,9 cm/s) ilerleyen robot T1'e göre **hareketsizdir**. Örnek: robot t=10,0'da 0,10 m'ye girer, 2 cm/s ile 5,5 s hizalanır, t=15,5'te oturur, şarj t=16,0'da başlar. Jüri (4.3: "doğru konuma geldiğinde 5 s") → Geçti (Δ = 0,5 s). v2.1: t_varış = 10,0, Δ = 6,0 → **Kaldı**.
- **Yaklaşma durağı:** robot 0,08 m'de 1,5 s durur, sonra yerleşir (t=13), şarj t=16,5. T7 "o hareketsiz aralığın başı" hangi aralık olduğunu söylemiyor; ilki alınırsa Δ = 6,5 → Kaldı, jüri Geçti (Δ = 3,5).
- **Yarıçap:** robot ölçümde 0,11–0,20 m'de oturup şarj başlarsa (yerleşme tekrarlanabilirliği + kamera poz hatası, T6'nın kaydedildiği andaki denge eğimi) "şarj istasyonda ≤ 0,20 m" ✓ ama T7 hiç oluşmaz → 60 s zaman aşımı → Kaldı (G3-4).
**Gerekli:** t_varış = robotun **yerleşik konumuna** (t_şarj'dan sonra hareketsiz olduğu konum; Δ < 0 ise şarj sonrası ilk hareketsiz konum) **son kez** ≤ 0,03 m (T1 eşiği) yaklaştığı an; "istasyonda" koşulu yalnız bu konumun İstasyon noktasına ≤ 0,20 m olması. Böylece tek yarıçap (0,20 m) kalır, ara duraklar ve sürünme Δ'ya eklenmez. MD-13 G3 bitişi: "şarj başladı + yerleşik konumda T1 sağlandı". Test: G3-4, G3-6, G3-6b.

## Öneriler

- **W1 — T1 0,03 m gerçek robotla doğrulansın:** Dengedeki robotun yerinde salınımı + 2–3 m'den ArUco poz gürültüsü 1 s'de 3 cm'yi aşarsa G2 durma, A4 ve T7 hiç sağlanmaz → zaman aşımı Kaldı. MD-8'e kabul kriteri: robot dururken 1 s konum aralığının dağılımı ölçülür, eşik %99'unu kapsar.
- **W2 — O2-7 (eski V3):** Otomatik "kutu ayrıldı" kanıtı varken sonradan belirsizlik ve "Kutu robotta" beyanı gelirse hangisi geçerli, yazılmalı (öneri: otomatik kanıt).
- **W3 — S6 Kaldı ve G4 varyantları (eski V5):** Hâlâ çizilmedi; "ölçülemedi" gerekçesinin ve "yaklaşık" t_şarj (T8 yedeği) işaretinin görünümü de eklenmeli.
- **W4 — Canvas `Gorev-Kriterleri` başlığı** "v2" yazıyor, rozet "v2.1"; başlık sürümsüz olsun.
- **W5 — G2 bitiş anı:** Otomatik bitiş 3,0 s'de tetiklendiğinden "durma ≥ 3,0 s" her zaman tam sınırda ölçülür (S6 "3,0 s"). Kayan nokta için `SpecConfig` karşılaştırmasında ε kullanılmalı ya da bitiş 3,0 s + 1 kare sonra yapılmalı (G2-7).

## PO yanıtı (v2.2)
- **N1:** T7 yeniden tanımlandı: varış = son durma konumuna (P_son) ≤ 0,03 m **son giriş** anı; istasyon için tek yarıçap 0,20 m (P_son ve şarj anı). G3 otomatik bitişi: şarj başladıktan sonra istasyonda 1 s hareketsiz.
- **Y8 kalıntıları:** "Geçme kriterleri ›" adı her yerde aynı; S2b zaman aşımı göreve göre; S4 G4 satırı A4 → A5; MD-10 O4 maddesi genişletildi.
- **W1:** MD-8'e gerçek robotla işaretçi oynama ölçümü eklendi. **W2:** kamera ayrılmayı gördüyse kamera kanıtı beyandan önce gelir (T9). **W3:** MD-11'e tasarım notu.
- **Bağımsız doğrulama:** N1 düzeltmesi ayrı bir inceleme turundan geçmedi; MD-10'da Tester, `task-criteria-scenarios.md`'deki G3-4, G3-6, G3-6b satırlarını v2.2'ye göre birim testi olarak doğrulayacak.

---

# v2.2 kontrol

- **İnceleyen:** Reviewer (yazarlardan ayrı alt ajan), 24.11.2026
- **İncelenen:** `main` @ `7ed7f07`: `docs/task-criteria.md` v2.2, `docs/protocol.md`, `docs/backlog.md`, `docs/ekip-talepleri.md`, `docs/design/screens/*.md`, canvas (`Gorev-Kriterleri`, `S2-Panel`, `S2b`, `S3`, `S4`, `S6` `.dc.html`)
- **Karar:** **Düzeltme gerekli (tek satır).** N1, Y4, Z4, Y8, Z9 kapandı. T7/G3 kuralı tüm test satırlarında jüriyle aynı ya da jüri lehine sonuç veriyor; "jüri Geçti, uygulama Kaldı" üreten yeni bir karar hatası bulunmadı. Tek zorunlu bulgu N2: danışmana gidecek D1 sorusunda eski varış tanımı (≤ 10 cm) kalmış.
- Test senaryoları v2.2'ye göre güncellendi: N1 satırları "✓ v2.2", yeni kenar durumları G3-13…G3-16, G4-8b/8c. Önerilere bağlı satırlar "⚠ R<n>" ile işaretli (`docs/test-plans/task-criteria-scenarios.md`).

## Durum tablosu

| # | Durum | Kanıt (v2.2) | Kalan |
|---|---|---|---|
| N1 G3/G4 varış anı, yarıçap | **Kapandı** | T7 (satır 29): varış = P_son'a ≤ 0,03 m **son giriş**; "istasyonda" = P_son ≤ 0,20 m; şarj anı ≤ 0,20 m (satır 92). G3 otomatik bitiş (satır 84), MD-13 (backlog satır 197), canvas `Gorev-Kriterleri` G3 ve tanımlar | Kenar durumlar → R1–R4 (karar dışı ya da jüri lehine) |
| Y4 G3 Δ < 0, varış anı | **Kapandı** | N1 ile. G3-6: Δ = 2,0 ✓ (jüri 0,5 ✓); G3-6b: Δ ≈ 4,1 ✓ (jüri 3,5 ✓) | – |
| Z4 G3 yerleşme anı | **Kapandı** | N1 ile | – |
| Y8 Belge tutarlılığı | **Kapandı** | 4 kalıntı giderildi: `s2-dashboard.md:12` "Geçme kriterleri ›"; `s2b-task-criteria.md:14` göreve göre zaman aşımı; `s4-live-test.md:13` "Hareket başladı → A4 → A5"; `backlog.md:158` O4 tam metin | v2.2'nin açtığı yeni kalıntı → **N2** |
| Z9 Belge tutarlılığı | **Kapandı** | Y8 kalıntı 1 ile | – |
| W1 T1 eşiği gerçek robotla | Backlog'da | MD-8 (backlog satır 135) | v2.2 G3 bitişini de T1'e bağladı; önemi arttı (G3-14) |
| W2 Kamera kanıtı > beyan | **Kapandı** | T9 (satır 31) | Test O2-7 ✓ v2.2 |
| W3 S6 varyantları | Backlog'da | MD-11 tasarım notu | – |
| W4 Canvas başlığı | **Kapandı** | `Gorev-Kriterleri` başlık + "v2.2" | – |

### T7 / G3 kenar durum yürüyüşü

| Durum | Örnek | Jüri | v2.2 | Not |
|---|---|---|---|---|
| Yavaş hizalanma (G3-6) | 2 cm/s, t=15,5'te durur, şarj 16,0 | ✓ (0,5) | ✓ Δ = 2,0 | Varış 1,5 s erken ama eşiğin altında |
| Yaklaşma durağı (G3-6b) | 0,08 m'de 1,5 s, 13,0'te oturur, şarj 16,5 | ✓ (3,5) | ✓ Δ ≈ 4,1 | Durak P_son'a > 0,03 m, sayılmaz |
| Yarıçap (G3-4) | P_son 0,11 / 0,21 m | ✓ / ? | ✓ / ✕ (zaman aşımı) | Tek yarıçap ✓; 0,21'de neden yazımı → R3 |
| Δ < 0 (G3-5) | şarj 9,8'de 0,12 m'de | ✓ | ✓ | – |
| Şarjdan sonra geri kayma (G3-13) | 10–12 durur, şarj 12, 0,05 m geri kayıp durur | ✓ (2,0) | ✓ Δ ≈ −0,2 | Karar doğru; rapordaki Δ jüriden farklı (bilgi) |
| Hiç tam durmama (G3-14) | şarjdan sonra 1 s'de 4 cm salınım | ✓ | ✕ zaman aşımı | W1'e bağlı; v2.1'de de T7 oluşmazdı, yeni değil |
| Şarj 0,20 m dışında başlar (G3-15) | 0,25 m'de temas, sonra oturur | ✓? | ✕ | [U] eşiği; T6 tekrarlanabilirliği ölçülünce ayarlanır |
| Zaman aşımı sınırı (G3-16, G4-11) | şarj 59,5 s, robot zaten hareketsiz | ✓ | ✓ ya da ✕ | "şarjdan sonra 1 s" okumasına bağlı → R2 |
| G4 A4 ↔ geriye dönük varış (G4-8) | hedefte bekleme yok, istasyonda 50–56 durur | ✕ | ✕ | Varış 50, A4 aralığı varıştan sonra |
| G4 A4 ↔ şarjdan sonra kayma (G4-8b) | bekleme yok, istasyonda 50–55,2 durur, şarj 55,0, 5 cm geri kayar | ✕ | **✓** | Yanlış Geçti → R1 |

Bulgu: T7 tanımı "son giriş" olduğu için ölçüm gürültüsü ve küçük hareketler varışı yalnız **geciktirir**, Δ'yı küçültür; Δ < 0 kuralı da şarj ≤ 0,20 m'de ise geçirir. Bu yüzden G3 kararı jüri aleyhine sapmaz (ilkeye uygun). Bedeli ters yönde: yanlış "Geçti" (R1, R4).

## Yeni zorunlu bulgu

**N2 — D1 sorusunda eski varış tanımı** — `docs/ekip-talepleri.md:48`
D1 danışmana "istasyona varış ≤ 10 cm" tanımını onaylatmak istiyor; v2.2'de böyle bir eşik yok (T7: P_son'a ≤ 0,03 m son giriş; istasyonda: P_son ≤ 0,20 m). Danışman 10 cm'yi onaylarsa uygulamanın kullanmadığı bir tanım onaylanmış olur ve D1'in amacı (jüriyle aynı yorum) boşa gider.
**Gerekli:** D1 örneği: "hareketsiz = 1 s'de ≤ 3 cm oynama; istasyonda = son durma konumu kayıtlı istasyon noktasına ≤ 20 cm; varış = son durma konumuna 3 cm içine son giriş anı".

## Öneriler

- **R1 — A4 istasyon bölgesinde sayılmasın (yanlış Geçti):** Varış artık geriye dönük ve şarjdan sonraki küçük bir hareket (geri kayma, 3 cm'yi aşan itme, tek karelik işaretçi sıçraması) onu ileri atabiliyor. G4-8b: hedefte bekleme yok, istasyonda 50–55,2 s hareketsiz, şarj 55,0, robot 0,1 m/s ile 5 cm geri kayıyor → t_varış ≈ 55,4 → A4 = 50–55,2 (5,2 s) ✓, Δ < 0 ✓ → **Geçti**; jüri Kaldı (hedefte bekleme yok). 2 cm/s ile 7 s istasyona sürünme de (T1'e göre "hareketsiz") aynı sonucu verir (G4-8c). Öneri: A4 aralığı **İstasyon noktasına > 0,20 m** olmalı (ya da robotun istasyon yarıçapına son girişinden önce bitmeli).
- **R2 — "Şarjdan sonra ≥ 1 s hareketsiz" ve zaman aşımı sınırı:** (a) Robot şarjdan önce zaten hareketsizse bitiş t_şarj anında mı (pencere zaten sağlanmış), yoksa t_şarj + 1 s'de mi? Metin iki türlü okunuyor (G3-6, G3-11). (b) İkinci okumada şarj 59,5 s'de (G4'te 299,5 s) gelince bitiş 60,5 s olur → "zaman aşımı" Kaldı; v2.1 aynı denemeye Geçti diyordu (G3-16, G4-11). Öneri: zaman aşımı **t_şarj**'a uygulansın (şarj süre içinde başladıysa yerleşme doğrulaması için +2 s beklenir), "≥ 1 s" T1 penceresinin t_şarj'dan sonra **sağlanması** olarak yazılsın.
- **R3 — P_son'un kesin tanımı ve tanımsız olduğu durumlar:** (a) P_son = son T1 penceresinin **ortanca** konumu (tek kare değil), testler deterministik olsun. (b) "Testi Bitir" ya da zaman aşımında robot hareketsiz değilse P_son = istasyon yarıçapındaki son hareketsiz konum; o da yoksa "istasyonda: ölçülemedi". (c) Zaman aşımı raporunda [Ş]/[U] satırları yine doldurulsun; G3-4 (0,21 m) gerekçesi "zaman aşımı" değil "istasyonda değil (0,21 m)" olsun.
- **R4 — Varış gürültüye dayanıklı olsun:** "Son giriş" tek bir aykırı kareyle ileri kayar. Robot t=10'da yerleşip şarj t=16'da başlarsa (jüri Kaldı, Δ = 6) t=15'teki tek karelik 4 cm sıçrama t_varış'ı 15'e taşır → Δ = 1 → Geçti. Öneri: konum izine 0,2 s ortanca filtre ya da "< 0,3 s süren çıkışlar yok sayılır" kuralı; eşikler `SpecConfig`'te. W1 ölçümüyle birlikte değerlendirilsin.
- **R5 — S4/S6 geriye dönük varışı göstermeli:** Varış ve A4 ("varıştan önce") test bitene kadar kesinleşmiyor. S4'te G3 "Δ" ve G4 "A4" satırları bitişe kadar "geçici" gösterilmeli; S6 G3/G4 raporunda P_son'un istasyona uzaklığı ve t_varış yazılmalı (MD-11 W3 notuna eklenebilir). Küçük: S6 canvas "Durdu 00:09.0 → Bitir 00:12.4" (3,4 s) ile "Durma 3,0 s" hâlâ çelişkili (eski V5).

## PO yanıtı (v2.3)
- **N2:** `ekip-talepleri.md` D1 örneği v2.2+ tanımına çevrildi (robot istasyonda = son durma konumu istasyon noktasına ≤ 20 cm).
- **R1:** A4 yalnız robot İstasyon noktasına > 0,20 m uzaktayken sayılır.
- **R2:** G3/G4 otomatik bitişi = şarj sonrası istasyonda hareketsiz olunan ilk an; zaman aşımı şarj başlangıcına uygulanır (P_son için en çok +5 s).
- **R3:** P_son = son hareketsiz 1 s penceresinin medyanı; robot durmadıysa son 1 s medyanı + not; zaman aşımında tüm satırlar doldurulur, neden önceliği tanımlandı.
- **R4:** T0: 0,2 s medyan filtre, 0,3 s'den kısa sıçramalar yok sayılır.
- **R5:** S4'te Δ, varış ve G4 A4/A5 "geçici"; S6'da son konumun istasyona uzaklığı ve varış anı; canvas S6 olay zamanı (Durdu 00:09.4) düzeltildi.
- Test planındaki ⚠ R satırları MD-10 Tester'ı tarafından v2.3 beklentisiyle birim testine çevrilecek.

---

# v2.3 kontrol

- **İnceleyen:** Reviewer (yazarlardan ayrı alt ajan), 24.11.2026
- **İncelenen:** `main` @ `568364f`: `docs/task-criteria.md` v2.3, `docs/ekip-talepleri.md`, `docs/backlog.md` (MD-6, MD-10, MD-13), `docs/design/screens/s2b-task-criteria.md`, `s4-live-test.md`, `s6-result.md`, canvas `Gorev-Kriterleri`, `S2b-GorevDetay`, `S6-Sonuc` `.dc.html` (salt okunur). Kapsam: yalnız N2, R1–R5 ve v2.3'ün açtığı değişiklikler.
- **Karar:** **Düzeltme gerekli.** N2 ve R1–R5 kapandı; ⚠ R test satırlarının hepsi v2.3'te jüriyle aynı sonucu veriyor (G3-13 ve G3-14 de artık jüriyle aynı). Bir zorunlu bulgu (N3: yavaş son yanaşmada varış erken, jüri Geçti → uygulama Kaldı) ve üç küçük metin kalıntısı (K1–K3) var. N3 v2.3'ün getirdiği bir hata değil; v2.2'deki T7 tanımında vardı, önceki turda yalnız 2 cm/s örneğiyle bakıldığı için kaçtı.
- **Geliştirmeye hazır mı:** **Evet, bir koşulla.** MD-10'un G1, G2, T0–T6, T8–T12, O1–O6 kısmı ve MD-13 bugünkü metinle başlayabilir. G3/G4 varış hesabı (T7) N3 düzeltmesinden sonra kodlanmalı; düzeltme tek satırlık bir tanım + bir `SpecConfig` alanı.

## Durum tablosu

| # | Durum | Kanıt (v2.3) | Kalan |
|---|---|---|---|
| N2 D1 varış tanımı | **Kapandı** | `ekip-talepleri.md:48` "robot istasyonda = son durma konumu istasyon noktasına ≤ 20 cm"; 10 cm kalktı | Varış tanımı D1 örneğinde yok (bilgi; N3 düzeltilince eklenebilir) |
| R1 A4 istasyon bölgesi dışında | **Kapandı** | `task-criteria.md:110` "> 0,20 m … İstasyon bölgesindeki bekleme sayılmaz"; canvas `Gorev-Kriterleri` A4; `s4-live-test.md:13` | G4-8b, G4-8c ✕ (jüri ✕). Hedef noktası istasyona ≤ 0,20 m ise A4 sayılmaz → Öneri V3 |
| R2 Bitiş anı, zaman aşımı | **Kapandı** | `task-criteria.md:85–86` "ilk an; şarj anında zaten hareketsizse bitiş t_şarj"; zaman aşımı t_şarj'a; tablo satır 123–124; `backlog.md:197` (MD-13); canvas "60 s / 300 s içinde şarj başlamazsa Kaldı" | `s2b-task-criteria.md:14` → K1; "+5 s" kapsamı → V1 |
| R3 P_son tanımı, neden önceliği | **Kapandı** | `task-criteria.md:30` P_son = son hareketsiz 1 s penceresinin medyanı; durmadıysa son 1 s medyanı + "robot durmadı"; satır 86 neden önceliği | `backlog.md:198` → K3 |
| R4 Gürültü | **Kapandı** | `task-criteria.md:23` T0 (0,2 s medyan, < 0,3 s sıçrama yok sayılır); T1 "T0 sonrası"; canvas tanımlar | T7-3: t_varış = 10,0 (jüri ✕, uygulama ✕). Canlı/son filtre farkı → V2 |
| R5 S4/S6 geriye dönük varış | **Kapandı** | `s4-live-test.md:12–13` "geçici"; `s6-result.md:7` P_son uzaklığı, varış anı, "yaklaşık"; canvas S6 "Durdu 00:09.4 → Bitir 00:12.4" (3,0 s) | `s6-result.md:8` hâlâ 00:09.8 → K2 |

### ⚠ R satırları ve v2.3'ün dokunduğu satırlar (T0, bitiş anı)

| Satır | Girdi (özet) | Jüri | v2.3 | Not |
|---|---|---|---|---|
| T7-3 | t=10'dan beri P_son'da, t=15'te tek kare 4 cm | ✕ (Δ = 6) | ✕, t_varış = 10,0 | T0 sıçramayı siler |
| G3-4 | 0,11 / 0,21 m'de durur, şarj başlar | ✓ / ? | ✓ / ✕ "istasyonda değil (0,21 m)" | 0,21'de test t_şarj + 5 s'de biter (V1) |
| G3-6 | 2 cm/s hizalanma, durur 15,5, şarj 16,0 | ✓ (0,5) | ✓ Δ = 2,0, bitiş 16,0 | – |
| G3-13 | 10–12 durur, şarj 12,0, sonra 5 cm geri kayar | ✓ (2,0) | ✓ Δ = 2,0 (bitiş 12,0, kayma ölçüme girmez) | v2.2'deki Δ = −0,2 farkı kalktı |
| G3-14 | şarjdan sonra 1 s'de 4 cm salınım | ✓ | ✓ (bitiş t_şarj + 5 s, P_son = son 1 s medyanı, "robot durmadı", Δ ≈ 2) | v2.2'de zaman aşımı ✕ idi; +5 s'nin genel kural olduğu okumasıyla (V1) |
| G3-16 | t=50'den beri istasyonda, şarj 59,5 | ✕ (Δ = 9,5) | ✕ gerekçe Δ, zaman aşımı değil; bitiş 59,5 | Varyant: t=56'dan beri → Δ = 3,5 ✓ (jüri ✓) |
| G4-8 | bekleme yok; istasyonda 50–56, şarj 54 | ✕ | ✕ (bitiş 54,0) | – |
| G4-8b | bekleme yok; 50–55,2 istasyonda, şarj 55,0, geri kayma | ✕ | ✕ (A4 ≤ 0,20 m'de, bitiş 55,0) | – |
| G4-8c | 50–57 istasyona 2 cm/s sürünme, şarj 57,5 | ✕ | ✕ (sürünme 0,14 m içinde) | – |
| G4-11 | istasyonda hareketsiz, şarj 299,9 / 300,1 | ✓ / – | ✓ (bitiş 299,9) / ✕ "şarj başlamadı" | [U] zaman aşımı |

T0 ile T1/T12 arasında çelişki yok: medyan filtre ve kısa sıçrama kuralı hareketsizliği yalnız **uzatır**, varışı yalnız **geciktirir** (Δ küçülür, jüri lehine); T12 işaretçinin hiç görünmemesine bakar, filtreden etkilenmez. P_son elle bitişte tanımlı (son hareketsiz pencere ya da son 1 s medyanı); elle bitişte Kaldı'ya yol açan bir durum bulunmadı.

## Yeni zorunlu bulgu

**N3 — Yavaş son yanaşmada varış erken: jüri Geçti, uygulama Kaldı** — `docs/task-criteria.md:30` (T7), `:24` (T1)
T1'e göre ≤ 3 cm/s ilerleyen robot "hareketsiz"dir ve T7 varışı "P_son'a ≤ 0,03 m son giriş" olarak alır. Robot son 3 cm'yi v hızla yanaşırsa varış, robotun gerçekten durduğu andan **0,03 / v** saniye önce sayılır: 2 cm/s'de 1,5 s (G3-6, eşik altında kaldığı için önceki turda geçti), **1 cm/s'de 3 s, 0,5 cm/s'de 6 s**.
- **Örnek (G3-17):** Robot istasyona 10 cm/s ile gelir, son 5 cm'yi hassas yanaşma için 1 cm/s ile yapar, t=20,0'da durur; şarj t=23,0'da başlar. Jüri (4.3: "doğru konuma geldikten sonra 5 s içinde"): Δ = 3,0 → **Geçti**. v2.3: bitiş 23,0, P_son = durduğu konum, P_son'a 3 cm içine son giriş t=17,0 → Δ = 6,0 → **Kaldı**. Aynısı G4 A5'te.
- Δ < 0 kuralı kurtarmaz (Δ pozitif); T0 filtre kurtarmaz (gürültü yok).
**Gerekli:** Varış yarıçapı T1 eşiğinden ayrılsın ve küçültülsün: T7 "Varış = robotun P_son'a ≤ **r_varış** mesafeye son kez girdiği an", `SpecConfig.arrivalRadius` [U], öneri **0,01 m** (T0 sonrası). Hata 1 cm/s'de 1 s'ye iner; ölçüm gürültüsü son girişi yalnız geciktirdiğinden (Δ küçülür) küçük yarıçap jüri aleyhine sapma getirmez. Değer W1/MD-8 oynama ölçümüyle doğrulansın. Test: G3-17 (aşağıdaki test planında), G3-6 beklentisi Δ = 1,0 olur.

## Metin kalıntıları (küçük, doğrudan çelişki)

- **K1** `docs/design/screens/s2b-task-criteria.md:14` "G3 60 s, G4 300 s; '… içinde bitmezse Kaldı'" ↔ `task-criteria.md:86, 103` ve canvas `Gorev-Kriterleri` ("60 s / 300 s içinde **şarj başlamazsa** Kaldı"). Şarjı 59,5 s'de başlayıp 60,5 s'de biten deneme Geçti olabilir; S2b metni kullanıcıya bunun tersini söylüyor. G3/G4 için metin "… içinde şarj başlamazsa Kaldı" olmalı.
- **K2** `docs/design/screens/s6-result.md:8` "Durdu 00:09.8 · Bitir 00:12.4" (2,6 s) ↔ canvas S6 "00:09.4" ve "Durma 3,0 s ≥ 3 s ✓". R5'in küçük maddesi canvas'ta düzeldi, md'de kaldı.
- **K3** `docs/backlog.md:198` (MD-13) "neden 'zaman aşımı'" ↔ `task-criteria.md:86` neden önceliği (istasyonda değil → şarj başlamadı → zaman aşımı). Ayrıca `backlog.md:105` (MD-6) ve `task-criteria.md:126` "en az 5 dakika" ↔ G4 şarj 300 s'de başlarsa test 305 s'ye kadar sürer; "≥ 305 s" (ya da "5 dk + P_son payı") yazılmalı.

## Öneriler (en çok 3)

- **V1 — "+5 s" kuralı genel olsun:** `task-criteria.md:86` "+5 s"ı zaman aşımı cümlesinin içinde veriyor. Robot şarjdan sonra istasyonda hiç hareketsiz olmazsa (G3-14) ya da 0,20 m dışında durursa (G3-4) bitişin **her zaman** en geç t_şarj + 5 s olduğu G3 otomatik bitiş satırına yazılsın; aksi halde biri testi 60 s'ye kadar sürdürüp zaman aşımı Kaldı'sı yazabilir (G3-14 jüri ✓).
- **V2 — T0 canlı ve son değerlendirmede aynı sonuç:** Kısa sıçramanın < 0,3 s olduğu ancak 0,3 s sonra bilinir. MD-13 otomatik bitişi, MD-10'un sonradan filtreyle vereceği koşul sağlanmadan tetiklenmemeli (bitiş ≥ 0,3 s gecikmeli ya da bitişte son değerlendirme yeniden yapılır); medyan penceresi kare cinsinden tek sayı olsun (15 fps'te 3 kare). W5 (G2 3,0 s sınırında ε) ile birlikte MD-10/MD-13 kabul kriterine eklenebilir.
- **V3 — A4 istasyon bölgesi raporu:** İstasyon bölgesinde (≤ 0,20 m) ≥ 5 s bekleme olduysa S6'da "bekleme istasyon bölgesinde, sayılmadı (x m)" [B] satırı çıksın; G4 ön koşuluna "hedef nokta istasyona > 0,20 m" eklensin (S2b G4 sekmesi). Hedefi istasyona çok yakın kuran bir denemede Kaldı'nın nedeni görünür olur.

## PO yanıtı (v2.4)
- **N3:** Varış yarıçapı T1'den ayrıldı: P_son'a ≤ **0,01 m** son giriş (`SpecConfig.arrivalRadius`). G3-17: Δ = 4,0 → Geçti (jüri 3,0, Geçti).
- **K1:** S2b zaman aşımı metni göreve göre ("şarj başlamazsa Kaldı"). **K2:** `s6-result.md` olay zamanı 00:09.4. **K3:** MD-13 neden önceliği `task-criteria.md` ile aynı; kayıt süresi 6 dakika.
- **V1:** G3 bitişi en geç t_şarj + 5 s (genel kural). **V2:** canlı bitiş filtrelenmiş konumlarla; medyan penceresi tek sayıda kare. **V3:** S6'da "istasyon yanında bekleme – sayılmadı" bilgisi; G4 ön koşulu: hedef istasyona > 0,20 m.
