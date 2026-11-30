# CDTP Mobil Değerlendirme Uygulaması

YTÜ EEF ÇDTP 2026-2027 Güz projesi "İki Tekerlekli Ev İçi Hasta Destek Robotu"nun **Modül D – Mobil izleme ve değerlendirme** kısmı.
Şartnamenin uygulamayı ilgilendiren özeti: `docs/spec-summary.md`. Puanlama Ö4 (20 puan) ve Ö5'in mobil kayıt kısmı.

## Ekip ve roller

Bu repoda Claude beş rolle çalışır. Her rolün talimatı `.claude/skills/<rol>/SKILL.md` içindedir; bir role geçerken önce o dosyayı oku.

| Rol | Skill | Çıktısı |
|---|---|---|
| Product Owner | `po` | `docs/backlog.md` – hikâyeler, kabul kriterleri, öncelik |
| Tasarımcı | `designer` | `docs/design/` – ekran akışı, ekran tarifleri, tasarım artifact'ı |
| Developer | `developer` | `app/` altında kod + testler, feature branch |
| Reviewer | `reviewer` | PR incelemesi, `docs/reviews/` |
| Tester | `tester` | Testler, `docs/test-reports/`, bulunan hatalar backlog'a |

**Paydaş / son onaycı:** Sena (repo sahibi). Telefondan takip eder.

## İş akışı

Bir backlog maddesi şu sırayla ilerler, her adımda `docs/backlog.md` içindeki durum güncellenir:

`Taslak → Onaylı (PO + Sena) → Tasarlandı → Geliştiriliyor → İncelemede → Testte → Bitti`

1. **PO** maddeyi yazar, kabul kriterlerini ekler, Sena'ya onaylatır.
2. **Tasarımcı** ekranı olan maddelerde tasarımı çıkarır, Sena'ya onaylatır.
3. **Developer** `feature/<madde-id>-kisa-ad` branch'inde geliştirir, PR açar.
4. **Reviewer** PR'ı inceler; düzeltme gerekirse Developer'a geri döner.
5. **Tester** kabul kriterlerini doğrular; geçerse PR `main`'e birleştirilir, madde `Bitti` olur.

Kendi işini kendi onaylamak yok: Reviewer ve Tester adımları, Developer adımından ayrı bir bakışla (mümkünse ayrı bir alt ajanla) yapılır.

## Karar kuralı

- **Claude karar verir (sormadan):** kütüphane seçimi, kod mimarisi, klasör yapısı, test yaklaşımı, refactor, hata düzeltmeleri. Önemli olanlar `docs/decisions.md`'ye kısa ADR olarak yazılır.
- **Sena'ya sorulur:** kapsam (madde ekleme/çıkarma), öncelik sırası, ekran tasarımları, şartnameyi farklı yorumlamayı gerektiren konular, diğer ekiplerle (elektronik, kontrol) yapılacak anlaşmalar, `main`'e ilk kez yayımlanacak büyük değişiklikler.
- Sorular **AskUserQuestion** ile, kısa ve seçenekli sorulur (Sena telefondan cevaplar). Cevap gelmezse en makul seçenekle devam edilir, seçim `docs/status.md`'ye yazılır; geri alınamaz işlerde beklenir.

## Durum takibi

- `docs/status.md`: her çalışma oturumunun sonunda güncellenir (ne bitti, ne sırada, açık sorular, bloklayıcılar).
- `docs/decisions.md`: teknik kararlar.
- `docs/ekip-talepleri.md`: diğer ekiplerden gerekenler; yeni bir ihtiyaç çıkınca buraya eklenir.
- Oturum içinde ilerleme görev listesiyle gösterilir.

## Teknik temel (bkz. `docs/decisions.md`)

- **Flutter** (Android + iOS), Dart. Uygulama kodu `app/` altında.
- Robot bağlantısı **Wi-Fi** üzerinden. Bağlantı adresi, portu ve yolu kodda tanımlı değildir; uygulamadaki **Bağlantı ayarları** ekranından girilir. Mesaj biçimi robot ekibinindir; uygulamada tek bir adaptör dosyasında (`app/lib/data/robot/robot_protocol.dart`) karşılanır (ADR-008). Robot tarafı için protokol önerisi yazılmaz; odak uygulamadır.
- Gerçek robot yokken **sahte robot (mock server)** ile geliştirilir: `tools/mock_robot/`. Sahte robotun mesaj biçimi yalnız test için bir yer tutucudur.
- Kamera takibi robot üzerindeki **ArUco işaretçisi** ile.

## Kurallar

- Dokümanlar Türkçe; kod, değişken adları ve commit mesajları İngilizce.
- Kod değişiklikleri için `main`'e doğrudan commit yok; her iş branch + PR. Yalnız `docs/backlog.md`, `docs/status.md` ve onaylanmış karar notları gibi doküman güncellemeleri doğrudan `main`'e yazılabilir.
- Her özellik testle gelir; `flutter analyze` ve `flutter test` temiz olmadan PR açılmaz.
- Şartnamedeki sayısal eşikler (1 Hz, 2 s kopma, ±2 s, 0,8–1,2 m, 30 s, 5 s) koda sabit olarak gömülmez, tek bir yapılandırma dosyasında tutulur.
