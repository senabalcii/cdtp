# Test Senaryoları: Görev Değerlendirme Kriterleri (G1–G4, O1–O6)

Sahibi: Tester. Kaynak: `docs/task-criteria.md` (23.11.2026 taslağı), inceleme: `docs/reviews/task-criteria-and-design.md`.
Hedef: MD-10 (değerlendirme motoru) bu senaryoların **hepsini** birim testi olarak geçmeli. MD-13 (otomatik bitiş) senaryoları ayrıca işaretlidir.

## Test yaklaşımı
- Değerlendirme motoru **saf fonksiyon** olarak test edilir: girdi = zaman damgalı iz (`t` s, test başlangıcına göre)
  - kamera: `pose(t) = (x, y, yaw)` metre/derece, robot işaretçisi; `station` = kalibrasyonda kaydedilen istasyon noktası
  - telemetri: `(t_recv, seq, charging, tilt, state)`
  - kullanıcı beyanı: `payload ∈ {onBoard, dropped}`
  - çıktı = her kriter için (ölçülen, eşik, etiket, ✓/✕/bilgi) + karar + (G4) adım zamanları.
- Eşikler testte `SpecConfig`'ten okunur; testlerde sayı tekrar yazılmaz, `SpecConfig.x ± ε` kullanılır (eşik değişince testler anlamlı kalır).
- "Hareketsiz" tanımı henüz yok (inceleme Z2). Aşağıda **H(Δt)** = "Δt boyunca hareketsizlik eşiğini sağlayan iz" anlamında kullanılır; eşik tanımlanınca senaryolara sayı girer.
- Sınır gösterimi: ✓ = Geçti beklenir, ✕ = Kaldı beklenir.
- Gürültü: her kamera izine ±1 cm / ±1° deterministik (tohumlu) gürültü eklenmiş bir varyant da koşulur; karar değişmemeli (sınırdan ≥ 2 cm uzak durumlar için).

## Ortak kurallar (her görevde)

| ID | Senaryo | Girdi | Beklenen |
|---|---|---|---|
| O2-1 | Kopmasız | Telemetri her 1,00 s | O2 ✓ |
| O2-2 | Sınırda boşluk | Bir boşluk tam 2,00 s | O2 ✓ (≤ 2 s) |
| O2-3 | Sınırı aşan boşluk | Bir boşluk 2,01 s | O2 ✕, rapor kopma aralığını gösterir |
| O2-4 | Mock `dropout` | 3 s boşluk (seq 2 atlar) | O2 ✕ veya (Z8 kararından sonra) "uyarı"; kayıp seq = 2 raporda |
| O2-5 | Tek mesaj gecikmesi + titreşim | Boşluk 2,05 s | **Karar Z8'e bağlı** — şu anki kurala göre ✕; kural değişirse güncellenir |
| O3-1 | Ortalama sıklık | 30 mesaj / 30 s | Raporda 1,0 Hz, **karar etkilenmez** [B] |
| O4-1 | Eğim sınırı | max \|eğim\| 44,9° | O4 ✓ |
| O4-2 | Eğim sınırı | bir örnek 45,0° | O4 ✕ (`< 45` katı eşitsizlik) |
| O4-3 | Negatif eğim | −45,0° | O4 ✕ |
| O4-4 | `state=fallen` | eğim 5°, state `fallen` | O4 ✕ |
| O4-5 | `state` alanı yok | isteğe bağlı alan gelmiyor | O4 yalnız eğimle değerlendirilir, hata yok |
| O5-1 | Kutu robotta | payload onBoard, diğer her şey ✓ | Geçti; raporda kaynak "kullanıcı beyanı" |
| O5-2 | Kutu düştü | payload dropped, diğer her şey ✓ | Kaldı, gerekçe "Kutu düştü (kullanıcı beyanı)" |
| O5-3 | Beyan yok | payload null | Karar üretilmez (hata), rapor oluşmaz |
| O6-1 | Mühür hatası | video SHA hesaplanamıyor | Karar "Kaldı" değil "geçersiz/kayıt yok" (inceleme Ö8; kural netleşince) |
| OB-1 | [B] bağımsızlığı | Tüm [B] değerleri uç (ör. max eğim 44°, std 20°, hız 0) | Karar [Ş]/[U]'dan değişmez |
| OB-2 | Ortak kural önceliği | Görev kriterleri ✓, O4 ✕ | Kaldı; ihlal satırı en üstte |

## G1 Statik Denge

| ID | Senaryo | Girdi | Beklenen |
|---|---|---|---|
| G1-1 | Tam 30 s | Düşme yok, 30,0 s, uzaklaşma 0,05 m | ✓ |
| G1-2 | Sınır altı | Düşme t = 29,9 s (O4 ihlali) | ✕, denge süresi 29,9 s |
| G1-3 | Sınır | Düşme t = 30,0 s'de (sayaç 30,0'a ulaştı) | ✓ (≥ 30,0) — otomatik bitiş 30,0'da olduğundan düşme görülmez |
| G1-4 | Elle erken bitir | "Testi Bitir" t = 25 s, düşme yok | ✕, denge süresi 25,0 s |
| G1-5 | Uzaklaşma sınırı | max uzaklaşma 0,15 m | ✓ |
| G1-6 | Uzaklaşma aşıldı | 0,16 m | ✕ ([U]) |
| G1-7 | Geri dönen kayma | t=10'da 0,20 m, t=30'da 0,02 m | ✕ ("en büyük" uzaklaşma) |
| G1-8 | Otomatik bitiş (MD-13) | 30,0 s'de | Test kendiliğinden biter, S5'e geçer |
| G1-9 | Kalibrasyonsuz | ölçek yok | Uzaklaşma "ölçülemedi" → karar üretilmez/Kaldı (inceleme Z9-1; kural netleşince) |

## G2 Robot Yönlendirmesi (beklenen yön: İleri; her senaryo Geri için de aynalanır)

Yön ekseni = başlangıç `yaw`. Mesafe tanımı inceleme Z3'e göre netleşecek; aşağıda **Öklid** varsayılmıştır, izdüşüm seçilirse G2-9/10 beklentileri değişir.

| ID | Senaryo | Girdi | Beklenen |
|---|---|---|---|
| G2-1 | Tipik | +1,00 m eksen boyunca, sonra H(3,0 s) | ✓ |
| G2-2 | Mesafe alt sınır −1 cm | 0,79 m | ✕ |
| G2-3 | Mesafe alt sınır | 0,80 m | ✓ |
| G2-4 | Mesafe üst sınır | 1,20 m | ✓ |
| G2-5 | Mesafe üst sınır +1 cm | 1,21 m | ✕ |
| G2-6 | Kayan nokta | 0,8000000001 / 1,1999999999 | ✓ (karşılaştırma ε'suz, `SpecConfig.isDistanceInRange`) |
| G2-7 | Ters yön | −1,00 m (beklenen İleri) | ✕ yön |
| G2-8 | Önce geri sonra ileri | −0,10 m, sonra +1,10 m (net +1,00) | yön ✓ (net yer değiştirme), mesafe 1,00 ✓ |
| G2-9 | Yanal sınır | eksen 0,95 m, yanal 0,25 m | ✓ |
| G2-10 | Yanal aşıldı | eksen 0,95 m, yanal 0,26 m | ✕ ([U]) |
| G2-11 | Öklid/izdüşüm farkı | eksen 0,78 m, yanal 0,20 m (Öklid 0,805) | Öklid seçilirse ✓, izdüşüm seçilirse ✕ — **tanım kararı bekliyor (Z3)** |
| G2-12 | Durma sınırı | son konumda H(3,0 s) | ✓ |
| G2-13 | Durma kısa | H(2,9 s) sonra "Testi Bitir" | ✕ |
| G2-14 | Başta bekleme (MD-13) | t=0–4 s hareketsiz, t=4'te harekete başlar | Test t=3'te **bitmemeli**; hareket sonrası H(3 s)'de biter |
| G2-15 | Ara durak | 0,5 m git, H(3 s), 0,5 m daha git, H(3 s) | **Bitiş kuralına bağlı**: otomatik bitiş ilk durakta tetiklenirse mesafe 0,5 → ✕. Beklenen davranış PO'ya sorulmalı |
| G2-16 | Hiç hareket yok | 60 s hareketsiz | Zaman aşımı (tanımlanınca) → ✕, "hareket tespit edilmedi" |

## G3 Şarj Etme

`t_yer` = yerleşme anı, `t_şarj` = ilk `charging=true` **alım** zamanı. Z4/Z5 kararlarından önce "şu anki kural" ile yazılmıştır.

| ID | Senaryo | Girdi | Beklenen (şu anki kural) |
|---|---|---|---|
| G3-1 | Tipik | t_yer = 10,0; t_şarj = 13,0 | Δ = 3,0 ✓ |
| G3-2 | Sınır | Δ = 5,0 | ✓ |
| G3-3 | Sınır aşıldı | Δ = 5,1 | ✕ |
| G3-4 | Şarj yok | 60 s içinde `charging` hiç true olmuyor | Zaman aşımı ✕ |
| G3-5 | Yerleşme yarıçapı | istasyona 0,10 m'de, H(1 s) | yerleşme ✓ |
| G3-6 | Yarıçap dışı | 0,11 m'de durur, şarj başlar | yerleşme ✕ → ✕ |
| G3-7 | Δ < 0 (temasla şarj) | robot 0,05 m'ye girer t=9,6; t_şarj=10,0; H(1 s) t=10,6'da tamam | **Şu anki kural ✕ (Δ = −0,6)**. Z4 düzeltmesinden sonra beklenen ✓ — bu senaryo düzeltmenin kabul testi |
| G3-8 | Elle yerleştirme şüphesi | t_şarj=10, robot istasyondan 0,5 m uzakta | ✕, raporda not |
| G3-9 | Eğim sınırı | yerleşmeden önceki 1 s'de max \|eğim\| 15,0° | ✓ |
| G3-10 | Eğim aşıldı | 15,1° | ✕ ([U]) |
| G3-11 | `charging` true olmadan önce kopma | t=8–11 telemetri yok, t=11'de charging=true | O2 ✕ (şu anki kural); t_şarj belirsiz → raporda "en erken 8 s" |
| G3-12 | `charging` titremesi | true (t=12) → false (t=13) → true (t=14) | t_şarj = 12 (ilk true); raporda titreme notu |
| G3-13 | Mock `charging` senaryosu | `charging` t=8'den itibaren | Mock iziyle uçtan uca: t_şarj ≈ 8 s (± 1 s örnekleme) |
| G3-14 | Otomatik bitiş (MD-13) | charging=true görüldü | Test biter; **yerleşme tespiti tamamlanmadan bitmemeli** (Z4) |

## G4 Bütünleşik Görev

Adımlar sırayla: A1 → A2 → (A2b hedefte 5 s, Z1 eklenirse) → A3 → A4 → A5; A6 test sonunda.

| ID | Senaryo | Girdi | Beklenen |
|---|---|---|---|
| G4-1 | Tipik | H(5,0 s); 1,00 m git; 90° dön; istasyona yerleş; Δ = 2 s; onBoard | ✓; rapor her adımın zamanını listeler |
| G4-2 | A1 sınır | H(4,9 s) sonra hareket | ✕ A1 |
| G4-3 | A1 sınır | H(5,0 s) | A1 ✓ |
| G4-4 | A2 sınır | en uzak nokta 0,79 m | ✕ |
| G4-5 | A2 sınır | 0,80 m | ✓ |
| G4-6 | A3 sınır | yönelim değişimi 44,9° | ✕ |
| G4-7 | A3 sınır | 45,0° | ✓ |
| G4-8 | Sıra bozuk | önce 90° dön, sonra 1 m git | **Sıra kuralına bağlı**: "A2 sonra A3" katıysa ✕. 5.3 "ilerler ve yön değiştirir" sırayı şart koşmaz → PO'ya sorulmalı |
| G4-9 | A5 sınır | Δ = 5,0 / 5,1 s | ✓ / ✕ |
| G4-10 | A6 | dropped | ✕ |
| G4-11 | Zaman aşımı | şarj t = 180,0 / 180,1 s | ✓ / ✕ (zaman aşımının sonucu tanımlanınca; inceleme Ö5) |
| G4-12 | Hedefte bekleme (Z1) | hedefte H(4,9 s) / H(5,0 s) | ✕ / ✓ — Z1 kabul edilirse eklenir |
| G4-13 | İşaretçi kaybı dönüşte | 90° dönüşte işaretçi 2 s görünmüyor | A3 ölçülebilmeli (Z6 çözümü sonrası); şu an **belirsiz** |

## Deterministik teste çevrilemeyen / henüz çevrilemeyen kriterler

| Kriter | Neden | Gerekli karar |
|---|---|---|
| O1 Süre ±2 s (jüri kronometresi) | Uygulama jüri saatini bilmez; yalnız manuel testle (kronometre + video) doğrulanır | O1'i karar dışı uygulama gereksinimi yap (Z7); manuel senaryo: 3 ölçüm, \|uygulama − kronometre\| ≤ 2 s |
| "Hareketsiz" (G2 durma/bitiş, G3 yerleşme, G4 A1) | Sayısal eşik yok | Z2 |
| G2 net mesafe (Öklid/izdüşüm) | Tanım yok | Z3 |
| G2 otomatik bitiş | "Hareket başladıktan sonra" şartı yok | Z3 |
| G3 t_yerleşme ve Δ < 0 | Pencere başı/sonu ve negatif Δ kuralı | Z4 |
| G3/G4 Δ'nın gerçek dünyadaki doğruluğu | 1 Hz örnekleme ±1 s; birim testi deterministik ama ölçüm gerçeği yansıtmaz | Z5 (anında olay mesajı veya tolerans) |
| G3 istasyon noktası, G4 A3 dönüş, G2 yön işareti | Kamera kaynağının geometrisi tanımsız; tek işaretçi 90°'de kaybolur | Z6 |
| O5 / A6 yük durumu | Kullanıcı beyanı — test yalnız "beyana göre karar" mantığını doğrular, kutunun gerçek durumunu değil | Ö4 (kutu işaretçisi) |

## Manuel (gerçek telefon) senaryoları — MD-10 sonrası
1. G1: Robotu 35 s dengede bırak; jüri gibi kronometre tut. Uygulama süresi ile kronometre farkı ≤ 2 s; sonuç Geçti.
2. G2: Zemine 0,8 / 1,0 / 1,2 m bant işaretleri koy; robotu her birine sür. 0,8 ve 1,2'de karar Geçti, 0,7 ve 1,3'te Kaldı; ölçülen değer ile bant farkı ≤ 5 cm (MD-8).
3. G3: Robotu yaklaşma bölgesinden başlat, LED yandığı anı videodan oku; uygulamanın Δ'sı ile videodaki Δ farkını kaydet (Z5'in büyüklüğünü ölçmek için).
4. G4: Tam görevi 4 kez arka arkaya yap (Ö5); 4 rapor mühürlü ve sıralı.
