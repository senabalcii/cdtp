# S4 Canlı Test (dikey, koyu tema)

**Amaç:** Test sırasında jüriye ve kullanıcıya her şeyi uzaktan okunur şekilde göstermek. **Backlog:** MD-5, MD-6, MD-8, MD-9, MD-10, MD-13

## Yerleşim (yukarıdan aşağı)
1. **Kayıt satırı:** kırmızı ● KAYIT + görev adı (+ beklenen yön).
2. **Kamera önizlemesi** (~236 dp): işaretçi çerçevesi, başlangıç noktası, iz çizgisi, hedef bölge (G2'de 0,80–1,20 m yayı; G3'te istasyon).
3. **Sayaç** (`mm:ss.d`, 56 sp) + sağda iki rozet: **Hareket** (Statik denge / Hareket ediyor / Dönüyor / Toparlanıyor) ve **Yön** (İleri / Geri / Sağa / Sola).
4. **Görev kriterleri · canlı** kartı: seçili görevin `docs/task-criteria.md`'deki her [Ş]/[U] kriteri bir satır: durum ikonu (✓ sağlandı / … bekleniyor / ✕ ihlal), ad, kaynak + eşik, canlı ölçülen değer. Mesafe gibi aralıklı kriterlerde hedef bandı gösteren ilerleme çubuğu. Başlıkta "x / n sağlandı".
   - G1: Düşmeden geçen süre (ilerleme 0→30 s).
   - G2: Yön, Mesafe (düz uzaklık), Hareketten sonra durma.
   - G3: Robot istasyonda (≤ 0,20 m), Şarj başladı, Δ, Şarj istasyonda. Varış son durma konumundan geriye doğru hesaplandığı için Δ ve varış test bitene kadar **"geçici"** etiketiyle gösterilir.
   - G4: Hareket başladı → A4 (istasyon bölgesi dışında 5 s bekleme) → A5 (şarj) adımları; aktif adım vurgulu. A4 ve A5 test bitene kadar **"geçici"**. A1–A3 yalnız S6'da bilgi.
   - Yalnız [Ş]/[U] kriterleri; [B] değerler S6'da. Durum satırında kutu (✓ / belirsiz).
5. **Durum satırı:** Pil · Eğim · Bağlantı (Hz).
6. **Testi Bitir:** 1 s basılı tutulunca dolan çubuk.

## Durumlar
- İşaretçi kayıp (>1 s): önizleme üstünde turuncu şerit "İşaretçi görünmüyor".
- Bağlantı koptu: kırmızı şerit "Robot bağlantısı koptu – kayıt sürüyor".
- Otomatik bitiş: ekranda 3 s'lik "Görev tamamlandı" bildirimi → S5.
- Ekran test boyunca kapanmaz (wakelock).
