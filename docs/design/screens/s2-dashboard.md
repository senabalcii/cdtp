# S2 Ana Panel / Görev Seçimi

**Amaç:** Robotun canlı durumunu görmek, kalibrasyonu kontrol etmek, görev seçip testi başlatmak. **Backlog:** MD-4, MD-5

## Bileşenler (yukarıdan aşağı)
1. **Üst çubuk:** bağlantı rozeti (● Bağlı · 1,0 Hz), sağda Geçmiş ikonu.
2. **Canlı durum kartı** (iki sütun, büyük rakam):
   - Pil: `82 %` + pil ikonu; altında `⚡ Şarj oluyor` (yalnız `charging=true` iken, yeşil).
   - Eğim: `-1,8°` + yarım daire ibre (−30°…+30°); |eğim| > 10° turuncu.
   - Bayat veri (>2 s): değerler gri, "Bağlantı yok" etiketi.
3. **Kalibrasyon satırı:** "Kalibrasyon: ✓ Hazır (bugün 21:40)" veya "⚠ Kalibre edilmedi" + **Kalibre et** → S3.
4. **Görev kartları** (tek seçim, radio kart); alt satırda ölçülebilir geçti koşulu, başlıkta "Tüm kriterler ›" bağlantısı (kriter panosu):
   - Statik Denge — "≥ 30 s düşmeden · ≤ 0,15 m yerinde"
   - Robot Yönlendirmesi — "Yön doğru · 0,80–1,20 m · sapma ≤ 0,25 m · ≥ 3 s dur" (seçilince beklenen yön: İleri / Geri)
   - Şarj Etme — "Yerleşmeden sonra şarj ≤ 5 s içinde"
   - Bütünleşik Görev — "5 s denge → ≥ 0,8 m → ≥ 45° dönüş → yerleşme → şarj ≤ 5 s"
5. **Testi Başlat** (alt sabit, 64 dp, primary). Pasifse altında neden: "Robot bağlı değil" / "Görev seçin" / "Kalibrasyon gerekli".

## Durumlar
- Kalibrasyon yokken: **Statik Denge** başlatılabilir (karar kameraya dayanmaz; uyarı: "Kamera ölçümleri (uzaklaşma) raporda yer almayacak"). Diğer üç görevde Başlat pasif, neden: "Kalibrasyon gerekli".
