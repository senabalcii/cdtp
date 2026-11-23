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
