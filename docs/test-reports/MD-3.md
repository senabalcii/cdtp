# Test Raporu: MD-3 Robota bağlanma ve bağlantı takibi (PR #4)

- **Test eden:** Tester rolü (Developer'dan ayrı alt ajan; kriterlerden bağımsız türetilmiş testler)
- **Test edilen kod:** `4c048f6` (Developer'ın son commit'i) + Tester testleri
- **Ortam:** GitHub Actions `app.yml` (ubuntu-latest, Flutter stable, Python 3.12 sahte robot). Bulut çalışma alanında Flutter çalışmadığı için kanıt CI kontrol çıktısı ve ek açıklamalarıdır.
- **Tester'ın eklediği dosyalar:**
  - `app/test/acceptance/md3_link_controller_test.dart` — eşik sınırları, yeniden bağlanma, yarışlar (fake_async)
  - `app/test/acceptance/md3_address_test.dart` — adres biçimleri, kalıcılık
  - `app/test/acceptance/md3_screen_test.dart` — S1/S2 widget testleri, yalnız-ping kaynak koruması
  - `app/test/integration/md3_server_restart_test.dart` — gerçek WebSocket; sahte robot süreci SIGINT (Ctrl+C) ile 3 s durdurulup yeniden başlatılıyor
- **Sonuç (CI `9aca7cb`):** `flutter analyze` temiz, `flutter test` **+151 ~3: All tests passed!** (3 atlanan = bilinen bulgular, aşağıda). Son doküman commit'inin CI sonucu PR yorumunda.
- **Karar:** Kriter 1, 3, 4, 5 otomatik testlerde **geçti**; kriter 2 **kısmen** (temel eşikler geçti; yeniden bağlanmada yanlış "Koptu" — inceleme Z1). Ek olarak release derlemesinde İnternet izni yok (inceleme Z2) → gerçek telefonda kriterlerin hepsi risk altında. **Birleştirilmedi**; madde `Geliştiriliyor`'a dönmeli.

## Kriter → test → sonuç

| Kabul kriteri | Test(ler) | Sonuç | Kanıt |
|---|---|---|---|
| **K1** Adres girilebilir ve hatırlanır (varsayılan `192.168.4.1:8765`) | `md3_address_test.dart`: 10 geçerli biçim (`host`, `host:port`, boşluklu, `ws://`, `ws://…/`, `wss://`), 11 geçersiz biçim (`http://`, `:8765`, `ws://`, `-robot`, boşluk, `_`, harfli port…); `SharedPreferences` kaydet/yükle; "ilk açılış 192.168.4.1 → ws://192.168.4.1:8765/telemetry"; "yazılan adres kullanılır, kaydedilir, yeniden başlatmada görünür"; "geç yüklenen kayıt kullanıcının yazdığını ezmez"; "geçersiz adres: Türkçe mesaj, kaydedilmez, bağlanılmaz"; bağlıyken alan kilitli | **Geçti** | CI `9aca7cb` tümü geçti. Not: port aralığı denetlenmiyor (`:99999` kabul) — inceleme Ö7 |
| **K2** Durum: Bağlı / Zayıf (>1,5 s) / Koptu (>2 s) | `LinkMonitor` ms sınırları: 1499/1500 → Bağlı, 1501/1999/2000 → Zayıf, 2001 → Koptu; denetleyicide 1,5 s tam → Bağlı, 1,6 → Zayıf, 2,0 tam → Zayıf, 2,1 → Koptu; eşikler `SpecConfig`'ten; tik hizasız veride Koptu ≤ 2,0 s + 1 tik; `pong/hello/event`/bilinmeyen tip bağlantıyı "Bağlı" tutmaz; 15 çeşit bozuk çerçeve sayılır, çökmez; S1'de her durum **simge + Türkçe metin** (sync/check_circle/warning_amber/link_off); ulaşılamayan robotta Türkçe hata ve yeniden deneme | **Geçti** | CI `9aca7cb` |
| K2 (devam) — kullanıcı "Bağlantıyı kes" → "Bağlan" | `user disconnects and connects again` grubu (2 test) | **Kaldı** → `skip` (inceleme **Z1**) | CI `805252a` (skip'siz koşu): `Expected: LinkStatus.connecting, Actual: LinkStatus.lost`; aynı koşuda 5 hata = bu 2 + Ö2 testi + sonradan düzeltilen 2 Tester test hatası; skip'li koşu `dbb806e`'de hata sayısı 2'ye indi |
| K2 (devam) — hiç geçerli telemetri gelmeyen soket | `robot sends only malformed telemetry: never Bağlı` (geçti); `… Koptu stays after 2 s` | Geçti / **Kaldı** → `skip` (inceleme **Ö2**, kriter yorumu gerektirir) | CI `805252a`: `Expected: every element(LinkStatus.lost)` — durum Bağlanıyor/Zayıf/Koptu arasında dönüyor |
| **K3** Otomatik yeniden bağlanma; 3 s kopmada 2 s içinde "Koptu", sunucu dönünce kendiliğinden "Bağlı" | Denetleyici: mock tarzı 3 s sessizlik (Koptu son veriden 2001–2100 ms'de, veri gelene kadar Koptu kalır, veriyle anında Bağlı, `lostCount` 2, `dropouts` 1, tek yeni soket); sunucu öldürülüp 3 s kapalı (Koptu ≤ 2,1 s, 3 s'de ≤ 7 deneme, aynı anda en fazla 1 deneme, sunucu dönünce ≤ 500 ms'de Bağlı, sonra yeni soket açılmıyor); 3 s zaman aşımlı denemeler çakışmıyor; açık ama sessiz sokette ~2 s'de bir yeni soket, eskiler kapanıyor; `seq` boşlukları yeniden bağlanmalar arasında sayılıyor; yarışlar: bekleyen bağlanma sırasında `disconnect` / `disconnect+connect` / `dispose` (başarılı ya da hatalı sonuçla) → geç soket kapanır, zamanlayıcı kalmaz, istisna yok | **Geçti** | CI `9aca7cb`. **Gerçek soket (entegrasyon, notice):** `MD-3: measured: Koptu 2037 ms after last data, Bağlı 420 ms after restart, 6 attempts in 3 s down` (önceki koşular: 2040/422/5, 2042/399/6, 2035/423/6). Developer'ın mock `dropout` testi de geçti |
| **K4** Hz ve kayıp `seq` görünür | S1: başlangıçta "—" ve "0"; 1 Hz'de "1,0 Hz"; 3 mesaj kaybında "3"; 2 Hz robotta "2,0 Hz"; bozuk çerçevede "Bozuk mesaj" görünür; Ana Panel rozetinde Hz | **Geçti** | CI `9aca7cb`. Not: veri kesilince eski Hz 10 s görünmeye devam ediyor (inceleme Ö1); Z1 kayıp sayısını yanlış artırıyor |
| **K5** Hareket komutu gönderen kontrol yok | Her durumda S1 ve Ana Panel'de buton/IconButton/FAB/Slider/sürükleme metinlerinde hareket kelimesi yok; oturum boyunca gönderilen her mesaj `{type: ping, t_ms}`; **kaynak koruması:** `lib/` içinde `.sink.add(` yalnız `robot_connection.dart`'ta, `.sendText(` tek çağrı ve argümanı `OutgoingMessages.ping(`, `OutgoingMessages` içinde tek `static` | **Geçti** | CI `9aca7cb` |
| Diğer: dokunma hedefleri | Bağlan/Devam ≥ 64 dp, "Bağlantıyı kes" ≥ 48×48 dp | Geçti | CI `9aca7cb` |
| Diğer: küçük ekran 320×568 | Taşma yok; içerik ekrandan uzun, buton için kaydırma gerekiyor (SingleChildScrollView) | Geçti | CI `9aca7cb` |
| MD-1 regresyon | `test/acceptance/md1_*` değişmeden geçti (ADR-006 içe aktarma testi dahil) | Geçti | CI `9aca7cb` |

## Atlanan testler (bilinen bulgular)
| Test | Bulgu | Düzeltilince |
|---|---|---|
| `status is Bağlanıyor, not Koptu, before the first data` | İnceleme Z1 | `skip` kaldırılmalı, geçmeli |
| `messages the robot sent while the user was disconnected are not counted as lost…` | İnceleme Z1 | `skip` kaldırılmalı, geçmeli |
| `robot sends only malformed telemetry: Koptu stays after 2 s` | İnceleme Ö2 (kriter yorumu; Sena/PO karar verebilir) | Ö2 uygulanırsa `skip` kaldırılır |

## Tester'ın kendi test hataları (düzeltildi, kod değil)
- Hata metni kontrolü `InputDecorator`'ın solma animasyonunu beklemiyordu (`dbb806e`) → 300 ms bekleme.
- 320×568 ekranda buton görünür alanın dışındaydı; `tap` görünür alan dışına basamaz (`a494e7d`) → önce `ensureVisible`.

## Gerçek telefonda manuel test gereken kısım
Otomatik testler gerçek Wi-Fi, işletim sistemi izinleri (Android release İnternet izni — Z2, iOS yerel ağ izni — Ö8), gerçek ekran ve arka plana alma davranışını kapsamıyor. Adımlar: [`docs/test-plans/MD-3-manual.md`](../test-plans/MD-3-manual.md) (dizüstünde sahte robot, telefon aynı Wi-Fi'da, dizüstü IP'si girilir, Ctrl+C ile 3 s kopma, dropout senaryosu, Wi-Fi aç/kapa, uygulamayı yeniden başlatınca adres, yalnız-ping). Z1 ve Z2 düzeltildikten sonra Sena tarafından uygulanmalı.

## Backlog'a not
Bu rol `docs/backlog.md`'yi değiştirmedi (talimat gereği). Z1 için `MD-BUG` açılması ya da doğrudan PR #4'te düzeltilmesi önerilir: adımlar — bağlan, veri gelsin, "Bağlantıyı kes", 1 dk bekle, "Bağlan"; beklenen "Bağlanıyor…" ve kayıp 0; gerçekleşen hemen "Koptu" ve kayıp ≈ 60, kopma sayısı 1.
