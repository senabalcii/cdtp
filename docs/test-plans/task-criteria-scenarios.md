# Test Senaryoları: Görev Değerlendirme Kriterleri v2.3 (T0–T12, O1–O6, G1–G4)

Sahibi: Tester. Kaynak: `docs/task-criteria.md` **v2.3** (24.11.2026), protokol v0.2. İnceleme: `docs/reviews/task-criteria-and-design.md` ("v2 yeniden inceleme", "v2.1 kontrol", "v2.2 kontrol", "v2.3 kontrol").
Hedef: MD-10 (değerlendirme motoru) bu senaryoların **hepsini** birim testi olarak geçmeli. MD-13 (otomatik bitiş) senaryoları "(MD-13)" ile işaretli.
**✓ v2.1** = v2'de ⚠ Y<n> olan, v2.1'in kapattığı satır. **✓ v2.2** = v2.1'de ⚠ N1 olan ya da v2.2 ile değişen satır (beklenti v2.2 metniyle aynı). **✓ v2.3** = v2.2'de ⚠ R<n> olan ya da v2.3 ile (T0, bitiş anı, A4, zaman aşımı) değişen satır; beklenti v2.3 metniyle aynı. **⚠ N3** = beklenti "v2.3 kontrol" N3 düzeltmesine göredir (varış yarıçapı `SpecConfig.arrivalRadius`, öneri 0,01 m); "v2.3 metni" notu bugünkü metnin vereceği sonucu gösterir.

## Test yaklaşımı
- Değerlendirme motoru **saf fonksiyon**; girdi = test başlangıcına göre zaman damgalı iz (`t`, s):
  - kamera: robot işaretçisi `pose(t) = (x, y, θ)` (m, °), kutu işaretçisi `box(t)` (robot işaretçisine göre göreli konum), görünürlük bayrakları; `station` = T6 istasyon noktası
  - telemetri: `(t_recv, seq, t_ms, tilt, yaw, state, charging)`
  - olaylar: `charging_started/stopped (t_ms)`; saat ofseti (ping/pong) sabit verilir
  - kullanıcı beyanı: yalnız O2 "belirsiz" olduğunda `payload ∈ {onBoard, dropped}`
  - çıktı: her kriter için (ölçülen, eşik, kaynak, etiket, ✓ / ✕ / ölçülemedi / bilgi) + karar + gerekçe + (G4) adım zamanları
- Eşikler `SpecConfig`'ten okunur; testte sayı tekrar yazılmaz (`SpecConfig.x ± ε`).
- **H(Δt)** = Δt boyunca T1'i sağlayan iz (yalnız kamera: t'de biten 1 s pencerede konum aralığı ≤ 0,03 m). Süre, hareketsizliğin **başladığı** andan (ilk uygun pencerenin başı) ölçülür ✓ v2.1.
- Gürültü varyantı: kamera izine ±1 cm / ±1° tohumlu gürültü; sınırdan ≥ 2 cm / ≥ 2° uzak durumlarda karar değişmemeli.
- ✓ = Geçti, ✕ = Kaldı, ? = ölçülemedi.

## Ortak tanımlar (T)

| ID | Senaryo | Girdi | Beklenen |
|---|---|---|---|
| T0-1 | Tek kare sıçrama | sabit konumda tek kare 0,04 m | filtre sonrası sıçrama yok; hareketsizlik kesilmez ✓ v2.3 |
| T0-2 | Kısa çıkış sınırı | 0,05 m çıkış, süre 0,29 / 0,31 s | yok sayılır / sayılır ✓ v2.3 |
| T1-1 | Salınım sınırda | 1 s pencerede konum aralığı 0,030 m (her kademe ≥ 0,3 s, T0 değiştirmesin) | hareketsiz |
| T1-2 | Salınım aşıldı | 0,031 m | hareketsiz değil |
| T1-3 | Pencere tarihi | robot t=10,0'da durur | hareketsizlik başlangıcı 10,0 (pencere başı); ≥ 3 s durma t=13,0'da sağlanır ✓ v2.1 |
| T1-4 | Yaw T1'de yok | yaw 1 Hz, t=10–11 arasında 30° değişiyor, kamera konumu sabit | hareketsiz (T1 yalnız kamera; yaw yalnız [B]) ✓ v2.1 |
| T2-1 | Hareket başladı sınırı | başlangıçtan 0,099 / 0,100 m | yok / var |
| T2-2 | Dengede salınım | ±0,04 m salınım, 10 s | hareket başlamadı |
| T3-1 | Öklid | eksen 0,78 m, yanal 0,20 m | mesafe 0,805 m |
| T4-1 | Yön işareti | izdüşüm +0,90 / −0,90 m | İleri / Geri |
| T4-2 | Önce geri sonra ileri | −0,10 m, sonra +1,10 m (net +1,00) | İleri, mesafe 1,00 |
| T7-1 | İstasyonda sınırı | P_son İstasyon noktasına 0,200 / 0,201 m | istasyonda / değil ✓ v2.2 |
| T7-2 | Son giriş | robot P_son'a t=12'de 0,03 m içine girer, t=12,5'te 0,035 m'ye çıkar, t=13,0'te yeniden girer ve durur | t_varış = 13,0 (son giriş) ✓ v2.2 |
| T7-3 | Tek kare sıçrama | robot t=10'dan beri P_son'da; t=15,0'te tek kare 0,04 m | t_varış = 10,0 (T0 sıçramayı siler); t_şarj = 16 ise Δ = 6 → ✕ (jüri ✕) ✓ v2.3 |
| T8-1 | Saat eşlemesi | ofset = 1000 ms, olay `t_ms` = 11 000 | t_şarj = 10,0 s (telefon saati) |
| T8-2 | RTT seçimi | üç ping: RTT 40, 300, 60 ms | ofset en kısa RTT'li ölçümden |
| T9-1 | Kutu ayrılma sınırı | göreli kayma 0,09 / 0,15 / 0,20 / 0,21 m | robotta / robotta + uyarı [B] / robotta + uyarı / düştü ✓ v2.1 |
| T9-2 | Kutu yere düştü | kutu işaretçisi robot işaretçisinden 0,50 m ayrıldı | düştü ("zemin seviyesi" kuralı kaldırıldı) ✓ v2.1 |
| T10-1 | Eğim sınırı | max \|eğim\| 44,9° / 45,0° / −45,0° | düşmedi / düştü / düştü |
| T10-2 | `state=fallen` | eğim 5°, state `fallen` | düştü |
| T10-3 | `state` yok | alan gelmiyor | yalnız eğimle, hata yok |

## Ortak kurallar (her görevde)

| ID | Senaryo | Girdi | Beklenen |
|---|---|---|---|
| O1-1 | Düşme | görev kriterleri ✓, t=12'de eğim 50° | ✕, ihlal satırı en üstte |
| O2-1 | Kutu robotta (otomatik) | kutu işaretçisi hep görünür, kayma 0,02 m | O2 ✓, kaynak "kamera"; S5 açılmaz |
| O2-2 | Kutu düştü (otomatik) | t=8'de kutu robottan 0,50 m ayrıldı | ✕, gerekçe "Kutu düştü (kamera)"; S5 açılmaz |
| O2-3 | Kısa kayıp | kutu işaretçisi 2,0 s görünmüyor | O2 otomatik değerlendirilir, belirsiz değil |
| O2-4 | Belirsiz + beyan robotta | 2,1 s görünmüyor, beyan onBoard | O2 ✓, kaynak "kullanıcı beyanı" |
| O2-5 | Belirsiz + beyan düştü | 2,1 s görünmüyor, beyan dropped | ✕, "kullanıcı beyanı" |
| O2-6 | Belirsiz, beyan yok | 2,1 s görünmüyor, beyan null | rapor üretilmez (hata); S5 zorunlu |
| O2-7 | Otomatik kanıt beyanla çelişir | t=8'de kutu robottan > 0,20 m ayrıldı, sonra 3 s görünmedi, beyan onBoard | ✕ (kamera kanıtı beyandan önce gelir, T9) ✓ v2.2 |
| O3-1 | Mühür hatası | video SHA hesaplanamıyor | karar yok, "kayıt üretilemedi" (O3); "Geçti" asla yazılmaz |
| O4-1 | Kopmasız | telemetri her 1,00 s | kopma yok [B] |
| O4-2 | Sınırda boşluk | tek boşluk 2,00 / 2,01 s (telefon alım zamanı) | kopma değil / kopma (T11) ✓ v2.1 |
| O4-3 | Kopma, [Ş] kriteri kamera tabanlı | G2'de t=4–7 telemetri yok | G2 kararı etkilenmez; raporda kopma [B] |
| O4-4 | Kopma şarj anında | G3'te t_varış = 7,5; son `charging=false` örneği t_ms → 8,0; t=8–11 telemetri yok, olay kayboldu; ilk `charging=true` t_ms → 9,3 | T8 yedeği: t_şarj = 8,0 (aralığın başı, robot lehine, "yaklaşık") → Δ = 0,5 ✓ v2.1 |
| O4-5 | Kopma düşme penceresinde (G1) | t=15–18 telemetri yok, kamera işaretçisi sabit | T10 kamera yedeğiyle "düşmedi" → ✓ (O4: başka kaynaktan belirlendi) ✓ v2.1 |
| O5-1 | Veri sıklığı | 30 mesaj / 30 s | raporda 1,0 Hz [B], karar etkilenmez |
| O6 | Süre ±2 s | — | Karar dışı; yalnız manuel test (aşağıda) |
| OB-1 | [B] bağımsızlığı | tüm [B] değerleri uç (yanal sapma 0,5 m, G1 uzaklaşma 0,4 m, G3 eğim 20°) | karar yalnız [Ş]/[U]'dan |
| OB-2 | Ölçülemedi önceliği | bir [Ş] kriteri ?, diğerleri ✓ | ✕, gerekçe "ölçülemedi: <kriter>" |

## G1 Statik Denge

| ID | Senaryo | Girdi | Beklenen |
|---|---|---|---|
| G1-1 | Tipik | düşme yok, 32 s | ✓, süre ≥ 30,0 |
| G1-2 | Sınır altı | düşme t = 29,9 s | ✕, süre 29,9 s |
| G1-3 | Sınır | düşme t = 30,0 s | ✓ (≥ 30,0) ✓ v2.1 |
| G1-4 | Uzatma penceresinde düşme | düşme t = 31,0 s | ✓, raporda "30–32 s arasında düştü" [B] ✓ v2.1 |
| G1-5 | Elle erken bitir | "Testi Bitir" t = 25 s | ✕, süre 25,0 s |
| G1-6 | Uzaklaşma bilgi | en büyük uzaklaşma 0,40 m | ✓ (uzaklaşma [B]) |
| G1-7 | Kalibrasyonsuz | kalibrasyon yok | başlatılabilir; karar süreden; uzaklaşma "ölçülmedi" [B] |
| G1-8 | Otomatik bitiş (MD-13) | düşme yok | test 32,0 s'de kendiliğinden biter |
| G1-9 | Kutu düştü | t=20'de kutu robottan 0,50 m ayrıldı | ✕ (O2) |

## G2 Robot Yönlendirmesi (beklenen yön İleri; her senaryo Geri için aynalanır)

| ID | Senaryo | Girdi | Beklenen |
|---|---|---|---|
| G2-1 | Tipik | +1,00 m, sonra H(3,0 s) | ✓ |
| G2-2 | Mesafe sınırları | 0,79 / 0,80 / 1,20 / 1,21 m, H(3 s) | ✕ / ✓ / ✓ / ✕ |
| G2-3 | Kayan nokta | 0,8000000001 / 1,1999999999 | ✓ (`SpecConfig.isDistanceInRange`) |
| G2-4 | Ters yön | −1,00 m (beklenen İleri) | ✕ yön |
| G2-5 | Öklid | eksen 0,78, yanal 0,20 (0,805 m) | ✓ (T3) |
| G2-6 | Yanal sapma bilgi | eksen 0,95, yanal 0,40 | ✓ (yanal [B]) |
| G2-7 | Durma sınırı | H(2,9 s) sonra "Testi Bitir" / H(3,0 s) | ✕ / ✓ |
| G2-8 | Başta bekleme (MD-13) | t=0–4 hareketsiz, t=4'te hareket | t=3'te **bitmez**; hareket sonrası H(3 s)'de biter |
| G2-9 | **Ara durak (eldiven 2 × 0,5 m)** (MD-13) | 0,5 m, H(3,5 s), 0,5 m daha, H(3 s) | ✓, test ikinci duraktan sonra biter (ara durak < 0,80 m bitirmez) ✓ v2.1 |
| G2-10 | Kısa ara durak | 0,5 m, H(2 s), 0,5 m, H(3 s) | ✓ |
| G2-11 | Hiç hareket yok (MD-13) | 60 s hareketsiz | 60,0 s'de zaman aşımı → ✕, "zaman aşımı" |
| G2-12 | Zaman aşımı sınırı (MD-13) | durma t = 59,9 s'de tamamlanır / 60,1 s | ✓ biter / ✕ zaman aşımı |
| G2-13 | Kalibrasyonsuz | kalibrasyon yok | Başlat pasif (MD-5) |
| G2-14 | Durakta işaretçi kaybı | son 3 s'de işaretçi 1,0 / 1,5 s görünmüyor | takip sürer, ✓ / durma ? → ✕ "ölçülemedi" (T12 > 1,0 s, O4) ✓ v2.1 |
| G2-15 | Bant içinde erken duraklama | 0,85 m, H(3 s) | test biter, ✓ (mesafe ≥ 0,80 m) |

## G3 Şarj Etme

`t_varış` = T7 v2.3 (P_son = son hareketsiz 1 s penceresinin medyanı; P_son'a ≤ 0,03 m **son giriş**; istasyonda = P_son ≤ 0,20 m), `t_şarj` = T8 (olay, telefon saatine çevrilmiş). Otomatik bitiş: t_şarj'dan sonra istasyonda T1'in sağlandığı ilk an (robot zaten hareketsizse t_şarj); en geç t_şarj + 5 s. Zaman aşımı (60 s) t_şarj'a uygulanır. Aşağıda robot hızları sabit kabul edilmiştir.

| ID | Senaryo | Girdi | Beklenen |
|---|---|---|---|
| G3-1 | Tipik | t_varış = 10,0; t_şarj = 13,0 | Δ = 3,0 ✓ |
| G3-2 | Sınır | Δ = 5,0 / 5,1 | ✓ / ✕ |
| G3-3 | Şarj yok (MD-13) | 60 s içinde olay yok | 60,0 s'de zaman aşımı → ✕ |
| G3-4 | Yarıçap | robot İstasyon noktasından 0,11 / 0,21 m'de durur, şarj başlar | ✓ / ✕, gerekçe "istasyonda değil (0,21 m)"; 0,21'de test t_şarj + 5 s'de biter (zaman aşımı değil) ✓ v2.3 |
| G3-5 | **Δ < 0 (temasla şarj)** | 0,12 m'de t_şarj = 9,8; robot 0,1 m/s ile ilerleyip t=10,7'de 0,03 m'de durur | ✓, t_varış = 10,4, raporda Δ = −0,6 (şarj anında 0,12 ≤ 0,20 m) ✓ v2.2 |
| G3-6 | **Yavaş hizalanma** | t=10,0'da 0,10 m'ye girer, 2 cm/s ile hizalanır, t=15,5'te durur, t_şarj = 16,0 | bitiş 16,0 (robot şarj anında T1'e göre hareketsiz); v2.3 metni: t_varış = 14,0, Δ = 2,0 → ✓ (jüri 0,5) ✓ v2.3; ⚠ **N3** (r_varış 0,01): t_varış = 15,0, Δ = 1,0 ✓ |
| G3-6b | Yaklaşmada ara durak | t=10'da 0,08 m'de H(1,5 s), t=11,5–13'te yerleşir, t_şarj = 16,5 | durak P_son'a 0,08 > 0,03 m, sayılmaz; t_varış ≈ 12,44, Δ ≈ 4,1 → ✓ ✓ v2.2 (jüri 3,5) |
| G3-7 | Elle yerleştirme şüphesi | t_şarj = 10, robot istasyondan 0,5 m uzakta, sonra işaretçi kaybolur | ✕, raporda not |
| G3-8 | Eğim bilgi | yerleşmede eğim 20° | ✓ (eğim [B]) |
| G3-9 | Şarj titremesi | started t=12, stopped t=13, started t=14 | t_şarj = 12 (ilk), titreme notu |
| G3-10 | Olay yok, telemetri var | v0.1 robot / olay kayboldu; `charging` false (t_ms→11,2) → true (t_ms→12,2); t_varış = 8,0 | T8 yedeği: t_şarj = 11,2 "yaklaşık" → Δ = 3,2 ✓ v2.1 |
| G3-11 | Otomatik bitiş sırası (MD-13) | olay t=9 (Δ < 0), robot t=10'da istasyonda durur | test t=11'de biter (şarjdan sonra istasyonda T1 sağlandı), olaydan hemen sonra bitmez ✓ v2.2 |
| G3-13 | Şarjdan sonra geri kayma | t=10–12 istasyonda (0,02 m) durur, t_şarj = 12,0, 0,1 m/s ile 0,05 m geri kayar, t=12,5'te durur | bitiş 12,0 (şarj anında zaten hareketsiz), P_son = 10–12 konumu, t_varış ≈ 10,0, Δ = 2,0 → ✓ (jüri 2,0 ✓); kayma bitişten sonra, ölçüme girmez ✓ v2.3 |
| G3-14 | Hiç tam durmama | t=10'da yerleşir, t_şarj = 12; şarj sonrası 1 s pencerede 0,04 m salınım sürer | bitiş t_şarj + 5 = 17,0; P_son = son 1 s medyanı, not "robot durmadı"; salınım P_son'a ≤ 0,03 m içinde → t_varış ≈ 10,0, Δ ≈ 2,0 → ✓ (jüri ✓) ✓ v2.3 (+5 s'nin genel kural olması gerekir: "v2.3 kontrol" V1). W1 sürer |
| G3-15 | Şarj yarıçap dışında başlar | 0,25 m'de t_şarj = 10,0, robot t=10,5'te 0,02 m'de durur | ✕ (şarj anı ≤ 0,20 m [U] sağlanmadı); [U] eşiği T6 tekrarlanabilirliğine göre ayarlanır |
| G3-16 | Zaman aşımı sınırı (MD-13) | robot t=50'den beri / t=56'dan beri istasyonda hareketsiz, t_şarj = 59,5 | bitiş 59,5 (zaman aşımı değil); Δ = 9,5 → ✕ gerekçe Δ (jüri ✕) / Δ = 3,5 → ✓ (jüri ✓) ✓ v2.3 |
| G3-17 | **Yavaş son yanaşma** | 10 cm/s ile gelir, son 0,05 m'yi 1 cm/s ile yapar, t=20,0'da durur, t_şarj = 23,0 | v2.3 metni: t_varış = 17,0, Δ = 6,0 → ✕ (jüri 3,0 ✓); ⚠ **N3** (r_varış 0,01): t_varış = 19,0, Δ = 4,0 → ✓ |
| G3-12 | Mock uçtan uca | MD-16 `charging` senaryosu | olay `t_ms` ile Δ, mock'un bilinen değeri ± 0,1 s |

## G4 Bütünleşik Görev

Puanlanan sıra Ö5: kutu ile başla → hedefe git → hedefte 5 s bekle → istasyona yönel → şarj.

| ID | Senaryo | Girdi | Beklenen |
|---|---|---|---|
| G4-1 | Tipik (Ö5 sırası) | 1,0 m git; H(5,0 s); 90° dön; istasyona yerleş; Δ = 2 s; kutu robotta | ✓ (sıra T2 → A4 → A5; A3 [B]) ✓ v2.1 |
| G4-2 | Dönüş önce | 1,0 m git, 90° dön, H(5 s), yerleş, Δ = 2 | ✓ |
| G4-3 | A1 bilgi | başta bekleme yok, hemen hareket | ✓ (A1 [B]) |
| G4-4 | A2 bilgi | en uzak 0,70 / 0,80 m | ✓ / ✓ (A2 [B]) ✓ v2.1 |
| G4-5 | A3 bilgi | en büyük yaw değişimi 10 / 90° | ✓ / ✓ (A3 [B]) ✓ v2.1 |
| G4-6 | A4 sınırı | hedefte H(4,9 s) / H(5,0 s) | ✕ / ✓ |
| G4-7 | **Ara durak sonra bekleme** | 0,5 m, H(2 s), 0,5 m, H(5 s), dön, yerleş | ✓ (herhangi bir ≥ 5 s aralık) ✓ v2.1 |
| G4-8 | Beklemeyi istasyonda saymama | 5 s bekleme yok; istasyonda t=50–56 hareketsiz, t_şarj = 54 | bitiş 54,0; t_varış = 50, A4 aralığı yok (varıştan sonra ve istasyon bölgesinde) → ✕ ✓ v2.3 |
| G4-8b | Şarjdan sonra kayma A4'ü açar | bekleme yok; istasyonda t=50–55,2 hareketsiz, t_şarj = 55,0, 0,1 m/s ile 0,05 m geri kayar | bitiş 55,0 (kayma ölçüme girmez); 50–55,2 bekleme istasyon bölgesinde, A4 sayılmaz → ✕ (jüri ✕) ✓ v2.3 |
| G4-8c | İstasyona sürünme A4 sayılır | bekleme yok; t=50–57 istasyona 2 cm/s ile sürünür, t_şarj = 57,5 | sürünme İstasyon noktasına ≤ 0,14 m'de, A4 sayılmaz → ✕ (jüri ✕) ✓ v2.3 |
| G4-9 | Beklerken kutu düştü | H(5 s) sırasında t=+3'te kutu robottan 0,50 m ayrıldı | ✕ (A4 + O2) |
| G4-10 | A5 sınırı | Δ = 5,0 / 5,1 | ✓ / ✕ |
| G4-11 | Zaman aşımı (MD-13) | robot t=296'dan beri istasyonda hareketsiz, A4 sağlandı, şarj t = 299,9 / 300,1 s | ✓ (bitiş 299,9) / 300,0'da ✕, gerekçe "şarj başlamadı" (neden önceliği) ✓ v2.3 |
| G4-12 | Dönüşte işaretçi kaybı | 90° dönüşte robot işaretçisi 3 s görünmüyor | A3 yaw'dan [B]; kayıp aralığına bağlı [Ş] kriteri yoksa karar etkilenmez, ✓ (O4/T12) ✓ v2.1 |
| G4-13 | Adım zamanları | G4-1 | raporda T2, A4, A5 zamanları sıralı; A1–A3 [B] |

## Deterministik teste çevrilemeyen / henüz çevrilemeyen kriterler

| Kriter | Neden | Gerekli karar |
|---|---|---|
| O6 süre ±2 s (jüri kronometresi) | Uygulama jüri saatini bilmez | Karar dışı (v2 ✓); manuel senaryo 1 |
| T1 yön aralığı ve pencere tarihi | — | Kapandı (v2.1: yalnız kamera, pencere başı) |
| G2 otomatik bitiş, ara durak | — | Kapandı (v2.1: ≥ 0,80 m şartı) |
| G3 t_varış | — | Kapandı (v2.2: P_son'a son giriş, tek yarıçap 0,20 m; v2.3: R1–R4). Açık: **N3** (varış yarıçapı, yavaş yanaşma, G3-17) |
| G4 sıra ve A4 aralığı | — | Kapandı (v2.1) |
| Kamera/telemetri boşluğunda "ölçülemedi" sınırı, T9 | — | Kapandı (v2.1: T11, T12, O4, T9 > 0,20 m) |
| T8'in gerçek doğruluğu (CHG/STAT → olay gecikmesi) | Birim testi deterministik, gerçek gecikme robot firmware'ine bağlı | E7 cevabı + manuel senaryo 3 |
| G2 "Geri" yorumu | D3 cevabı (geri geri mi, dönüp başlangıca mı) | D3 |

## Manuel (gerçek telefon) senaryoları — MD-10 sonrası
1. **O6:** G1'i 3 kez yap, jüri gibi kronometre tut; \|uygulama − kronometre\| ≤ 2 s her denemede.
2. **G2:** Zemine 0,8 / 1,0 / 1,2 m bant işaretleri; robotu (ya da elle işaretçiyi) her birine götür. 0,8 ve 1,2'de Geçti, 0,7 ve 1,3'te Kaldı; ölçülen ile bant farkı ≤ 5 cm (MD-8). Eldivenle 2 × 0,5 m komutla da bir deneme. Gerçek robot dururken 1 s'lik konum aralığı ölçülsün (T1 0,03 m yeterli mi).
3. **G3:** Yaklaşma bölgesinden başlat; LED'in yandığı anı videodan oku; uygulamanın t_şarj'ı ile video farkı ≤ 0,2 s (E7). Yavaş hizalanan bir deneme ve şarjdan sonra robotun kıpırdadığı bir deneme (G3-6, G3-13, G3-14).
4. **Kutu:** Kutuyu robot üzerinde 5 cm kaydır (✓ beklenir), yere düşür (✕), kameradan 3 s gizle (S5 açılır).
5. **G4:** Tam görevi 4 kez arka arkaya yap (Ö5 sırası: hedef → 5 s bekle → dönüp istasyona); 4 rapor mühürlü ve sıralı, 4/4 Geçti.
6. **Uzun kayıt:** 5 dakikalık G4 kaydı kesintisiz (MD-6).
