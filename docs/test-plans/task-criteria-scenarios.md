# Test Senaryoları: Görev Değerlendirme Kriterleri v2 (T1–T10, O1–O6, G1–G4)

Sahibi: Tester. Kaynak: `docs/task-criteria.md` **v2** (23.11.2026), protokol v0.2. İnceleme: `docs/reviews/task-criteria-and-design.md` ("v2 yeniden inceleme").
Hedef: MD-10 (değerlendirme motoru) bu senaryoların **hepsini** birim testi olarak geçmeli. MD-13 (otomatik bitiş) senaryoları "(MD-13)" ile işaretli.
**⚠ Y<n>** işaretli satırların beklenen sonucu v2 yeniden incelemesindeki zorunlu bulguya bağlıdır: yazılı beklenti, bulgunun önerdiği düzeltmeye göredir; "v2 metni" sütunu/notu bugünkü metnin vereceği sonucu gösterir. Bulgu kapanınca not silinir.

## Test yaklaşımı
- Değerlendirme motoru **saf fonksiyon**; girdi = test başlangıcına göre zaman damgalı iz (`t`, s):
  - kamera: robot işaretçisi `pose(t) = (x, y, θ)` (m, °), kutu işaretçisi `box(t)` (robot işaretçisine göre göreli konum), görünürlük bayrakları; `station` = T6 istasyon noktası
  - telemetri: `(t_recv, seq, t_ms, tilt, yaw, state, charging)`
  - olaylar: `charging_started/stopped (t_ms)`; saat ofseti (ping/pong) sabit verilir
  - kullanıcı beyanı: yalnız O2 "belirsiz" olduğunda `payload ∈ {onBoard, dropped}`
  - çıktı: her kriter için (ölçülen, eşik, kaynak, etiket, ✓ / ✕ / ölçülemedi / bilgi) + karar + gerekçe + (G4) adım zamanları
- Eşikler `SpecConfig`'ten okunur; testte sayı tekrar yazılmaz (`SpecConfig.x ± ε`).
- **H(Δt)** = Δt boyunca T1'i sağlayan iz (1 s pencerede konum aralığı ≤ 0,03 m, yön aralığı ≤ 5°). Süre, hareketsizliğin **başladığı** andan ölçülür (⚠ Y6: v2 pencere tarihlemesini yazmıyor).
- Gürültü varyantı: kamera izine ±1 cm / ±1° tohumlu gürültü; sınırdan ≥ 2 cm / ≥ 2° uzak durumlarda karar değişmemeli.
- ✓ = Geçti, ✕ = Kaldı, ? = ölçülemedi.

## Ortak tanımlar (T)

| ID | Senaryo | Girdi | Beklenen |
|---|---|---|---|
| T1-1 | Salınım sınırda | 1 s pencerede konum aralığı 0,030 m, yön 5,0° | hareketsiz |
| T1-2 | Salınım aşıldı | 0,031 m **ya da** 5,1° | hareketsiz değil |
| T1-3 | Pencere tarihi | robot t=10,0'da durur | hareketsizlik başlangıcı 10,0 (pencere başı); ≥ 3 s durma t=13,0'da sağlanır ⚠ Y6 |
| T1-4 | Yön kaynağı 1 Hz | yaw yalnız t=10, 11'de örneklendi | Karar, pencere içindeki örnek sayısına bağlı olmamalı (kamera yönü kullanılır) ⚠ Y6 |
| T2-1 | Hareket başladı sınırı | başlangıçtan 0,049 / 0,050 m | yok / var |
| T2-2 | Dengede salınım | ±0,04 m salınım, 10 s | hareket başlamadı |
| T3-1 | Öklid | eksen 0,78 m, yanal 0,20 m | mesafe 0,805 m |
| T4-1 | Yön işareti | izdüşüm +0,90 / −0,90 m | İleri / Geri |
| T4-2 | Önce geri sonra ileri | −0,10 m, sonra +1,10 m (net +1,00) | İleri, mesafe 1,00 |
| T7-1 | Varış sınırı | istasyon noktasına 0,100 / 0,101 m | varış var / yok |
| T8-1 | Saat eşlemesi | ofset = 1000 ms, olay `t_ms` = 11 000 | t_şarj = 10,0 s (telefon saati) |
| T8-2 | RTT seçimi | üç ping: RTT 40, 300, 60 ms | ofset en kısa RTT'li ölçümden |
| T9-1 | Kutu kayması sınırı | göreli kayma 0,10 / 0,11 m | robotta / düştü (Öneri: göreli kayma yalnız uyarı, bkz. inceleme) |
| T9-2 | Kutu zeminde | kutu işaretçisi zemin seviyesinde | düştü ⚠ Y7 ("zemin seviyesi" tanımlanmalı) |
| T10-1 | Eğim sınırı | max \|eğim\| 44,9° / 45,0° / −45,0° | düşmedi / düştü / düştü |
| T10-2 | `state=fallen` | eğim 5°, state `fallen` | düştü |
| T10-3 | `state` yok | alan gelmiyor | yalnız eğimle, hata yok |

## Ortak kurallar (her görevde)

| ID | Senaryo | Girdi | Beklenen |
|---|---|---|---|
| O1-1 | Düşme | görev kriterleri ✓, t=12'de eğim 50° | ✕, ihlal satırı en üstte |
| O2-1 | Kutu robotta (otomatik) | kutu işaretçisi hep görünür, kayma 0,02 m | O2 ✓, kaynak "kamera"; S5 açılmaz |
| O2-2 | Kutu düştü (otomatik) | t=8'de kutu zeminde | ✕, gerekçe "Kutu düştü (kamera)"; S5 açılmaz |
| O2-3 | Kısa kayıp | kutu işaretçisi 2,0 s görünmüyor | O2 otomatik değerlendirilir, belirsiz değil |
| O2-4 | Belirsiz + beyan robotta | 2,1 s görünmüyor, beyan onBoard | O2 ✓, kaynak "kullanıcı beyanı" |
| O2-5 | Belirsiz + beyan düştü | 2,1 s görünmüyor, beyan dropped | ✕, "kullanıcı beyanı" |
| O2-6 | Belirsiz, beyan yok | 2,1 s görünmüyor, beyan null | rapor üretilmez (hata); S5 zorunlu |
| O2-7 | Otomatik kanıt beyanla çelişir | t=8'de kutu zeminde görüldü, sonra 3 s görünmedi, beyan onBoard | ✕ (otomatik "düştü" kanıtı beyanı geçersiz kılar) — v2 metni bu durumu tanımlamıyor, PO'ya |
| O3-1 | Mühür hatası | video SHA hesaplanamıyor | karar yok, "kayıt üretilemedi" (O3); "Geçti" asla yazılmaz |
| O4-1 | Kopmasız | telemetri her 1,00 s | kopma yok [B] |
| O4-2 | Sınırda boşluk | tek boşluk 2,00 s | kopma sayılmaz ⚠ Y7 (sınır yazılmalı) |
| O4-3 | Kopma, [Ş] kriteri kamera tabanlı | G2'de t=4–7 telemetri yok | G2 kararı etkilenmez; raporda kopma [B] |
| O4-4 | Kopma şarj anında | G3'te t=8–11 telemetri yok, olay kayboldu, t=11'de `charging=true` (t_ms → t=9,3) | ⚠ Y4/Öneri: telemetri `t_ms` aralığıyla Δ sınırlanabiliyorsa karar verilir; değilse ? → ✕ "ölçülemedi" |
| O4-5 | Kopma düşme penceresinde (G1) | t=15–18 telemetri yok, kamera işaretçisi sabit | ⚠ Y7: kamera yedeğiyle "düşmedi" → ✓; v2 metniyle ? → ✕ |
| O5-1 | Veri sıklığı | 30 mesaj / 30 s | raporda 1,0 Hz [B], karar etkilenmez |
| O6 | Süre ±2 s | — | Karar dışı; yalnız manuel test (aşağıda) |
| OB-1 | [B] bağımsızlığı | tüm [B] değerleri uç (yanal sapma 0,5 m, G1 uzaklaşma 0,4 m, G3 eğim 20°) | karar yalnız [Ş]/[U]'dan |
| OB-2 | Ölçülemedi önceliği | bir [Ş] kriteri ?, diğerleri ✓ | ✕, gerekçe "ölçülemedi: <kriter>" |

## G1 Statik Denge

| ID | Senaryo | Girdi | Beklenen |
|---|---|---|---|
| G1-1 | Tipik | düşme yok, 32 s | ✓, süre ≥ 30,0 |
| G1-2 | Sınır altı | düşme t = 29,9 s | ✕, süre 29,9 s |
| G1-3 | Sınır | düşme t = 30,0 s | ✓ (≥ 30,0) ⚠ Y5 |
| G1-4 | Uzatma penceresinde düşme | düşme t = 31,0 s | ✓, raporda "30–32 s arasında düştü" notu ⚠ Y5 (v2 metni: O1 ✕ → Kaldı) |
| G1-5 | Elle erken bitir | "Testi Bitir" t = 25 s | ✕, süre 25,0 s |
| G1-6 | Uzaklaşma bilgi | en büyük uzaklaşma 0,40 m | ✓ (uzaklaşma [B]) |
| G1-7 | Kalibrasyonsuz | kalibrasyon yok | başlatılabilir; karar süreden; uzaklaşma "ölçülmedi" [B] |
| G1-8 | Otomatik bitiş (MD-13) | düşme yok | test 32,0 s'de kendiliğinden biter |
| G1-9 | Kutu düştü | t=20'de kutu zeminde | ✕ (O2) |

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
| G2-9 | **Ara durak (eldiven 2 × 0,5 m)** (MD-13) | 0,5 m, H(3,5 s), 0,5 m daha, H(3 s) | ✓, test ikinci duraktan sonra biter ⚠ **Y3** (v2 metni: ilk durakta biter → 0,5 m → ✕) |
| G2-10 | Kısa ara durak | 0,5 m, H(2 s), 0,5 m, H(3 s) | ✓ |
| G2-11 | Hiç hareket yok (MD-13) | 60 s hareketsiz | 60,0 s'de zaman aşımı → ✕, "zaman aşımı" |
| G2-12 | Zaman aşımı sınırı (MD-13) | durma t = 59,9 s'de tamamlanır / 60,1 s | ✓ biter / ✕ zaman aşımı |
| G2-13 | Kalibrasyonsuz | kalibrasyon yok | Başlat pasif (MD-5) |
| G2-14 | Durakta işaretçi kaybı | son 3 s'de işaretçi 1,5 s görünmüyor | ⚠ Y7 (kural tanımsız) |

## G3 Şarj Etme

`t_varış` = T7 (⚠ Y4: öneri "son yaklaşmada istasyonda durma anı"), `t_şarj` = T8 (olay, telefon saatine çevrilmiş).

| ID | Senaryo | Girdi | Beklenen |
|---|---|---|---|
| G3-1 | Tipik | t_varış = 10,0; t_şarj = 13,0 | Δ = 3,0 ✓ |
| G3-2 | Sınır | Δ = 5,0 / 5,1 | ✓ / ✕ |
| G3-3 | Şarj yok (MD-13) | 60 s içinde olay yok | 60,0 s'de zaman aşımı → ✕ |
| G3-4 | Yarıçap dışı | robot 0,11 m'de durur, şarj başlar | ✕ (varış yok / şarj istasyonda değil) |
| G3-5 | **Δ < 0 (temasla şarj)** | 0,12 m'de t_şarj = 9,8; robot t=10,1'de 0,10 m'ye girer, 0,03 m'de durur | ✓, raporda Δ = −0,3 ⚠ **Y4** (v2 metni: "şarj anında ≤ 0,10 m" [U] ✕ → Kaldı) |
| G3-6 | **Yavaş hizalanma** | t=10,0'da 0,10 m'ye girer, 2 cm/s ile hizalanır, t=15,5'te durur, t_şarj = 16,0 | ✓ ⚠ **Y4** (v2 metni: Δ = 6,0 → ✕) |
| G3-7 | Elle yerleştirme şüphesi | t_şarj = 10, robot istasyondan 0,5 m uzakta, sonra işaretçi kaybolur | ✕, raporda not |
| G3-8 | Eğim bilgi | yerleşmede eğim 20° | ✓ (eğim [B]) |
| G3-9 | Şarj titremesi | started t=12, stopped t=13, started t=14 | t_şarj = 12 (ilk), titreme notu |
| G3-10 | Olay yok, telemetri var | v0.1 robot / olay kayboldu; `charging` false (t_ms→11,2) → true (t_ms→12,2); t_varış = 8,0 | t_şarj ∈ (11,2; 12,2] → Δ ≤ 4,2 → ✓ (Öneri: telemetri aralığı yedeği); v2 metni: ? → ✕ |
| G3-11 | Otomatik bitiş sırası (MD-13) | olay t=13, varış t=10 | test olay + 2 s'de biter (Y4 düzeltmesiyle), varış tespitinden önce bitmez |
| G3-12 | Mock uçtan uca | MD-16 `charging` senaryosu | olay `t_ms` ile Δ, mock'un bilinen değeri ± 0,1 s |

## G4 Bütünleşik Görev

Puanlanan sıra Ö5: kutu ile başla → hedefe git → hedefte 5 s bekle → istasyona yönel → şarj.

| ID | Senaryo | Girdi | Beklenen |
|---|---|---|---|
| G4-1 | Tipik (Ö5 sırası) | 1,0 m git; H(5,0 s); 90° dön; istasyona yerleş; Δ = 2 s; kutu robotta | ✓ ⚠ **Y1** (v2 metni: A3 A4'ten sonra → sıra ✕ → Kaldı) |
| G4-2 | Dönüş önce | 1,0 m git, 90° dön, H(5 s), yerleş, Δ = 2 | ✓ |
| G4-3 | A1 bilgi | başta bekleme yok, hemen hareket | ✓ (A1 [B]) |
| G4-4 | A2 sınırı | en uzak 0,79 / 0,80 m | v2: ✕ / ✓ ⚠ Y1 (öneri: A2 [B] → ikisi de ✓) |
| G4-5 | A3 sınırı | en büyük yaw değişimi 44,9 / 45,0° | v2: ✕ / ✓ ⚠ Y1 (öneri: A3 [B] → ikisi de ✓) |
| G4-6 | A4 sınırı | hedefte H(4,9 s) / H(5,0 s) | ✕ / ✓ |
| G4-7 | **Ara durak sonra bekleme** | 0,5 m, H(2 s), 0,5 m, H(5 s), dön, yerleş | ✓ ⚠ **Y2** (v2 metni: "A2'den sonra ilk hareketsiz aralık" kuralına göre ilk aralık 2 s ise ✕) |
| G4-8 | Beklemeyi istasyonda saymama | 5 s bekleme yok; istasyonda şarj olurken 10 s hareketsiz | ✕ (A4 yerleşmeden önce olmalı) ⚠ Y2 |
| G4-9 | Beklerken kutu düştü | H(5 s) sırasında t=+3'te kutu zeminde | ✕ (A4 + O2) |
| G4-10 | A5 sınırı | Δ = 5,0 / 5,1 | ✓ / ✕ |
| G4-11 | Zaman aşımı (MD-13) | şarj t = 299,9 / 300,1 s | ✓ / ✕ "zaman aşımı" |
| G4-12 | Dönüşte işaretçi kaybı | 90° dönüşte robot işaretçisi 3 s görünmüyor | A3 yaw'dan ölçülür (T5); konum ölçümü ⚠ Y7 |
| G4-13 | Adım zamanları | G4-1 | raporda A2, A3, A4, A5 zamanları sıralı |

## Deterministik teste çevrilemeyen / henüz çevrilemeyen kriterler

| Kriter | Neden | Gerekli karar |
|---|---|---|
| O6 süre ±2 s (jüri kronometresi) | Uygulama jüri saatini bilmez | Karar dışı (v2 ✓); manuel senaryo 1 |
| T1 yön aralığı (yaw 1 Hz) ve pencere tarihi | 1 s pencerede 0–2 yaw örneği; başlangıç anı tanımsız | Y6 |
| G2 otomatik bitiş, ara durak | Kural ilk durakta tetikleniyor | Y3 |
| G3 t_varış ve Δ < 0 | T7 ile "şarj anında istasyonda" [U] çelişiyor | Y4 |
| G4 sıra ve A4 aralığı | Ö5 sırasıyla çelişen A3 sırası; "ilk hareketsiz aralık" | Y1, Y2 |
| Kamera/telemetri boşluğunda "ölçülemedi" sınırı, T9 "zemin seviyesi" | Tanımsız | Y7 |
| T8'in gerçek doğruluğu (CHG/STAT → olay gecikmesi) | Birim testi deterministik, gerçek gecikme robot firmware'ine bağlı | E7 cevabı + manuel senaryo 3 |
| G2 "Geri" yorumu | D3 cevabı (geri geri mi, dönüp başlangıca mı) | D3 |

## Manuel (gerçek telefon) senaryoları — MD-10 sonrası
1. **O6:** G1'i 3 kez yap, jüri gibi kronometre tut; \|uygulama − kronometre\| ≤ 2 s her denemede.
2. **G2:** Zemine 0,8 / 1,0 / 1,2 m bant işaretleri; robotu (ya da elle işaretçiyi) her birine götür. 0,8 ve 1,2'de Geçti, 0,7 ve 1,3'te Kaldı; ölçülen ile bant farkı ≤ 5 cm (MD-8). Eldivenle 2 × 0,5 m komutla da bir deneme (Y3).
3. **G3:** Yaklaşma bölgesinden başlat; LED'in yandığı anı videodan oku; uygulamanın t_şarj'ı ile video farkı ≤ 0,2 s (E7). Yavaş hizalanan bir deneme (Y4).
4. **Kutu:** Kutuyu robot üzerinde 5 cm kaydır (✓ beklenir), yere düşür (✕), kameradan 3 s gizle (S5 açılır).
5. **G4:** Tam görevi 4 kez arka arkaya yap (Ö5 sırası: hedef → 5 s bekle → dönüp istasyona); 4 rapor mühürlü ve sıralı, 4/4 Geçti.
6. **Uzun kayıt:** 5 dakikalık G4 kaydı kesintisiz (MD-6).
