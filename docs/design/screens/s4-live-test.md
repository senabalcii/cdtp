# S4 Canlı Test (yatay)

**Amaç:** Test sırasında jüriye ve kullanıcıya her şeyi uzaktan okunur şekilde göstermek. **Backlog:** MD-5, MD-6, MD-8, MD-9, MD-13

## Yerleşim (yatay)
```
┌───────────────────────────────┬────────────────────┐
│ ● KAYIT  Robot Yönlendirmesi  │      00:12.4       │  ← sayaç (display 56 sp)
│                               ├────────────────────┤
│                               │ HAREKET            │
│     KAMERA ÖNİZLEMESİ         │ ➜ Hareket ediyor   │
│  (işaretçi çerçevesi,         │ YÖN                │
│   başlangıç noktası ●,        │ ↑ İleri            │
│   iz çizgisi)                 │ MESAFE             │
│                               │ 0,64 m             │
│                               ├────────────────────┤
│                               │ 🔋 82 %  ⚡   ∠ -1,8° │
│                               │ ● Bağlı 1,0 Hz     │
│                               ├────────────────────┤
│                               │ [■ Testi Bitir   ] │ ← basılı tut 1 s
└───────────────────────────────┴────────────────────┘
```

## Bileşenler
- **Kayıt rozeti:** kırmızı ● KAYIT + görev adı.
- **Kamera önizlemesi:** işaretçi etrafında çerçeve, başlangıç noktası, robotun izi (ince çizgi).
- **Sayaç:** `mm:ss.d`, testin başlangıç zaman damgasından.
- **Hareket:** Statik denge / Hareket ediyor / Dönüyor / Toparlanıyor (ikon + metin).
- **Yön:** İleri / Geri / Sağa / Sola (ok ikonu + metin), statikken "—".
- **Mesafe:** başlangıçtan net yer değiştirme, yalnız mesafe ölçen görevlerde.
- **Görev ilerlemesi (göreve göre):** Statik Denge'de `30 s` hedefe doğru ilerleme çubuğu; Şarj Etme'de "Şarj bekleniyor… / ⚡ Şarj başladı (3,2 s)".
- **Canlı pil/eğim/bağlantı** satırı.
- **Testi Bitir:** 1 s basılı tutulunca dolan çubuk; kısa basışta "Bitirmek için basılı tutun" ipucu.

## Durumlar
- İşaretçi kayıp (>1 s): önizleme üstünde turuncu şerit "İşaretçi görünmüyor".
- Bağlantı koptu: kırmızı şerit "Robot bağlantısı koptu – kayıt sürüyor".
- Otomatik bitiş: ekranda 3 s'lik "Görev tamamlandı" bildirimi → S5.
- Ekran test boyunca kapanmaz (wakelock).
