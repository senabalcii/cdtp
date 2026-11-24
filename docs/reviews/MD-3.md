# İnceleme: MD-3 Robota bağlanma ve bağlantı takibi (PR #4)

- **İnceleyen:** Reviewer rolü (Developer'dan ayrı alt ajan)
- **İncelenen commit:** `4c048f6` (`feature/MD-3-robot-connection`)
- **Kapsam:** `app/lib` (`core/robot_config.dart`, `data/robot/*`, `domain/link/*`, `features/connection/*`, `features/dashboard/dashboard_screen.dart`, `app.dart`), `app/pubspec.yaml`, `.github/workflows/app.yml`, Developer testleri
- **Ölçüt:** `docs/backlog.md` MD-3 kabul kriterleri, `docs/protocol.md` v0.2, `docs/design/screens/s1-connection.md`, ADR-006/007, `docs/task-criteria.md` T11
- **Karar:** **Değişiklik gerekli** — 2 zorunlu bulgu (Z1, Z2). Madde `Geliştiriliyor`'a dönmeli (backlog'u Developer/PO günceller; bu inceleme `docs/backlog.md`'ye dokunmadı).

## Kontrol listesi

| # | Madde | Sonuç |
|---|---|---|
| 1 | Kapsam | PR yalnız MD-3. Beş kriterin hepsi koda karşılık geliyor: adres (`robot_config.dart:23-46`, `address_store.dart`), durum (`link_monitor.dart:107-120`), yeniden bağlanma (`robot_link_controller.dart:108-161`, `:213-229`), Hz/kayıp `seq` (`link_monitor.dart:74-95`, `:135-145`; `connection_screen.dart:199-216`), yalnız `ping` (`robot_messages.dart` `OutgoingMessages`). S2 yalnız yer tutucu (MD-4/MD-5'e bırakılmış) — uygun. |
| 2 | Şartname sadakati | Eşikler `SpecConfig.linkWeakAfter` (1,5 s) ve `linkLostAfter` (2 s)'den geliyor; karşılaştırmalar katı (`>`), T11 ile uyumlu. Protokol değerleri (port, yol, tik, ping, yeniden deneme) `RobotConfig`'te; şartname eşiği değiller, ayrı tutulması doğru. "Koptu" en geç 2,0 s + 1 tik (100 ms) sonra görünüyor; CI'da gerçek soketle ölçülen 2040–2042 ms. |
| 3 | Değiştirilemez kayıt | İlgisiz (kayıt MD-7+). Ancak `dropouts`/`lostCount` ileride rapora gidecek; Z1 bu sayaçları bozuyor. |
| 4 | Hata durumları | Bozuk JSON, nesne olmayan JSON, eksik/yanlış tipli alan → `ProtocolException`, sayılıyor, çökme yok; bilinmeyen `type` yok sayılıyor. Soket kapanması, bağlanamama, sessiz soket ele alınmış. Eksikler: Z1, Ö1, Ö2. |
| 5 | Mimari | ADR-007'ye uygun: ayrıştırma/izleme/saat eşleme saf Dart, zaman dışarıdan. `package:flutter/material.dart` içe aktarması yok (ADR-006; MD-1 testi de bunu doğruluyor). UI'da iş mantığı yok. |
| 6 | Testler | Developer testleri anlamlı (fake_async ile eşik, yeniden bağlanma, yalnız ping; gerçek mock'la entegrasyon). MD-1 testlerinde tek değişiklik `widget_test.dart`'ta "Bağlan pasif" beklentisinin "etkin"e çevrilmesi — MD-3'ün amacı bu, gevşetme değil. `test/acceptance/md1_*` değişmemiş. |
| 7 | Okunabilirlik | İyi; yorumlar protokol/ADR'ye atıf yapıyor. `connection_screen.dart:67-150` girinti düzeni bozuk (Ö9). |
| 8 | Güvenlik | Gömülü IP yalnız varsayılan (şartname/ADR-002). Ağ girdisi doğrulanıyor. Gönderilebilen tek mesaj `ping`: `sendText` tek yerden, `OutgoingMessages.ping` ile çağrılıyor (Tester kaynak koruma testi ekledi). Hareket komutu API'si yok. |

### Yarış / zamanlayıcı analizi (sonuç: sağlam)
- `_generation` her `_open`, `disconnect`, `dispose`'da artıyor; bağlayıcı geleceği, `onDone/onError` ve yeniden deneme zamanlayıcısı eski nesli görünce hiçbir şey yapmıyor, geç gelen soketi kapatıyor (`robot_link_controller.dart:114-118`, `:143-145`, `:157`).
- Aynı anda en fazla bir bağlanma denemesi var: sessizlik kaynaklı yeniden açma yalnız `_connection != null` iken (`:225`), yeniden deneme yalnız `_connection == null` iken kuruluyor; `_scheduleRetry` öncekini iptal ediyor. Tester testlerinde `maxInFlight == 1`, 3 s kesintide 5–6 deneme (CI, gerçek soket).
- `disconnect`/`dispose` üç zamanlayıcıyı da iptal ediyor; bekleyen bağlanma sırasında `dispose` sonrası `pendingTimers` boş, geç gelen soket kapanıyor, `notifyListeners` dispose sonrası çağrılmıyor.
- Saat eşleme formülü doğru: ofset = robot_t − (gönderim + RTT/2), en kısa RTT'li örnek; negatif RTT atılıyor.

## Zorunlu bulgular

**Z1 — "Bağlantıyı kes" → "Bağlan" sonrası durum ve sayaçlar yanlış** (`robot_link_controller.dart:100-106`, `:81-97`; `link_monitor.dart:108`)
`disconnect()` `LinkMonitor`'ü (ve `_hello`, `_lastTelemetry`, `clockSync`'i) sıfırlamıyor. Sonuçlar:
1. Kullanıcı bağlantıyı kesip (ör. 1 dk sonra) yeniden bağlandığında, soket daha açılmadan durum **"Koptu"** oluyor (`statusAt` eski `_lastTelemetryAt`'ten ölçüyor). Beklenen "Bağlanıyor…". — Kriter 2.
2. İlk telemetri gelince kullanıcının bilerek kestiği süre bir **kopma (T11)** sayılıyor (`dropouts` 1) ve robotun o arada gönderdiği tüm `seq`'ler **kayıp mesaj** sayılıyor (1 dk'da ~60). — Kriter 4; ileride rapordaki O4/O5 verisini de bozar.
3. Başka bir adrese (başka robota) bağlanınca eski robotun kimliği ve sayaçları taşınıyor.

Kanıt: Tester testleri `md3_link_controller_test.dart` "user disconnects and connects again" grubu; CI `805252a`'da kaldı (`Expected: LinkStatus.connecting, Actual: LinkStatus.lost`). Şimdilik `skip` ile işaretli; düzeltmede `skip` kaldırılmalı.
Öneri: `connect()` kullanıcı isteğiyle yeni oturum başlatırken (`!_wanted`) monitörü sıfırlamak (yeni `LinkMonitor` ya da `reset()`), `_hello/_lastTelemetry/_lastEvent` ve `clockSync`'i temizlemek. Otomatik yeniden bağlanmada (aynı oturum) mevcut davranış korunmalı.

**Z2 — Android sürüm (release) derlemesinde İnternet izni yok** (`app/android/app/src/main/AndroidManifest.xml`)
`android.permission.INTERNET` yalnız `debug/` ve `profile/` manifestlerinde. `flutter build apk` (release) ile kurulan uygulama soket açamaz; ekranda sürekli "Robota ulaşılamadı" görünür. MD-3 uygulamaya ilk ağ erişimini getiriyor, bu yüzden bu PR'da eklenmeli: `<uses-permission android:name="android.permission.INTERNET"/>` ana manifeste. (Telefonda test için `docs/test-plans/MD-3-manual.md` adım 0'da da kontrol var.)

## Öneriler

**Ö1 — Koptu sırasında eski Hz değeri gösteriliyor** (`link_monitor.dart:135-145`)
Sıklık ilk→son varış arasından hesaplanıyor, "şimdi"ye kadar değil; veri kesilince 10 s boyunca "1,0 Hz" görünmeye devam ediyor (durum "Koptu" iken). Öneri: durum `lost` iken "—" göstermek ya da aralığı `now`'a kadar almak.

**Ö2 — Hiç geçerli telemetri gelmeyen bağlantıda durum dönüp duruyor** (`link_monitor.dart:108`, `robot_link_controller.dart:225-228`)
Soket açık, robot yalnız bozuk/eksik alanlı mesaj gönderiyorsa (ör. elektronik ekibiyle şema uyuşmazlığı) durum ~2,1 s'de bir Bağlanıyor → Zayıf → Koptu → Bağlanıyor döner; "Koptu" yalnız yeni soket açılana kadar (milisaniyeler) görünür. ADR-007'deki "veri gelene kadar Koptu kalır" bu durumda sağlanmıyor. Ayrıca Zayıf evresinde **Devam** etkin oluyor (bkz. Ö3) — hiç veri gelmemişken. Tester testi `robot sends only malformed telemetry: Koptu stays after 2 s` CI `805252a`'da kaldı; `skip` ile işaretli. Öneri: bir kez "Koptu"ya düşen oturum ilk geçerli telemetriye kadar "Koptu" kalsın; "Bozuk mesaj" sayısı zaten görünüyor.

**Ö3 — Zayıf durumda Devam etkin** (`connection_screen.dart:65-66`)
Tasarım: "Bağlıyken birincil buton Devam olur". Kodda Zayıf'ta da etkin. Makul bir tercih olabilir ama tasarımdan sapma; Tasarımcı/Sena onayı alınmalı ya da yalnız Bağlı'da etkin olmalı.

**Ö4 — S1 tasarımından küçük sapmalar** (`connection_screen.dart:106-143`)
- "Hata" durumu tasarımda kırmızı kart + "Tekrar dene"; kodda hata metni adres alanının altında, durum kartı gri "Bağlanıyor…" (otomatik yeniden deneme olduğu için "Tekrar dene" gereksiz olabilir — tasarım notu güncellenmeli).
- "Bağlanıyor" durumunda buton içinde dönen gösterge yok, yalnız metin.
- Port ayrı "gelişmiş" alan yerine `host:port` olarak tek alanda. Kullanışlı; tasarım dokümanına işlenmeli.

**Ö5 — Robot yeniden başlayınca saat eşlemesi sıfırlanmıyor** (`robot_link_controller.dart:174-178`)
`clockSync.reset()` yalnız `robot_id` değişince çağrılıyor. Aynı robot yeniden başladığında (`seq` geriler, `t_ms` sıfırlanır) son 10 örnekteki eski, düşük RTT'li örnekler ~10 s boyunca yanlış ofset verir. MD-3 kriteri değil, ama MD-10 (T8 şarj anı) öncesi düzeltilmeli: `seq <= last` ya da `t_ms` gerilerse `clockSync.reset()`.

**Ö6 — İkili (binary) çerçeveler sessizce atılıyor** (`robot_connection.dart:36`)
Bozuk mesaj sayacına girmiyor; robot yanlışlıkla ikili gönderirse kullanıcı hiçbir işaret görmez. Sayılmalı.

**Ö7 — Port aralığı doğrulanmıyor** (`robot_config.dart:23-39`)
`192.168.4.1:99999` kabul ediliyor, sonra sonsuz "ulaşılamadı" döngüsü. 1–65535 dışını "Geçersiz adres" saymak yeterli.

**Ö8 — iOS yerel ağ izni metni** (`app/ios/Runner/Info.plist`)
iOS 14+ yerel ağdaki cihaza bağlanırken izin sorar; `NSLocalNetworkUsageDescription` ile Türkçe gerekçe eklenmeli. Gerçek iPhone'da manuel testle doğrulanmalı.

**Ö9 — CI ve biçim**
- `app.yml` bildirim adımı `tail -n 6` ile sınırlı; entegrasyon testi sayısı arttıkça satırlar kaybolur. Hata ek açıklamalarında `head -40` var ama GitHub adım başına 10 hata ek açıklaması gösteriyor; adı "error" içeren geçen testler (ör. `robot_messages_test.dart` satırları) bu 10'u boşa harcıyor. `[E]` satırlarını önce yazdırmak daha iyi olur.
- `connection_screen.dart:67-150` girintisi `LayoutBuilder` eklenince kaymış; `dart format` ile düzeltilmeli.

## Sonuç
Bağlantı katmanı genel olarak dikkatli yazılmış: yarışlar nesil sayacıyla doğru kapatılmış, zamanlayıcı sızıntısı yok, eşikler katı ve yapılandırmadan, yalnız `ping` gönderilebiliyor. Z1 (yeniden bağlanmada yanlış durum/sayaçlar) ve Z2 (release'te ağ izni) düzeltilince birleştirilebilir.

## Developer yanıtı
- **Z1 giderildi:** Kullanıcı yeni oturum başlatınca (`connect`, önceki durum "bağlı değil") `LinkMonitor.startSession` tüm sayaçları ve zamanları sıfırlıyor; `hello`, son telemetri, son olay ve saat eşlemesi de temizleniyor. Otomatik yeniden bağlanma davranışı değişmedi. Skip'li 2 Z1 testi açıldı.
- **Z2 giderildi:** `INTERNET` izni ana `AndroidManifest.xml`'de (release dahil).
- **Ö1:** Veri 2 s'den uzun kesilince Hz gösterilmiyor ("—").
- **Ö2:** Hiç geçerli telemetri gelmezse sessizlik oturum başlangıcından sayılıyor; durum yeniden bağlanmalarda "Koptu"da kalıyor. Skip'li test açıldı.
- **Ö3:** "Devam" yalnız "Bağlı"da etkin.
- **Ö5:** `seq` geriye giderse (robot yeniden başladı) saat eşlemesi sıfırlanıyor.
- **Ö6:** İkili çerçeveler bozuk mesaj sayılıyor.
- **Ö7:** Port 1–65535 dışıysa adres geçersiz.
- **Ö8:** iOS `NSLocalNetworkUsageDescription` eklendi.
- **Ö4 (tasarım sapmaları), Ö9 (CI bildirim sınırı, girinti):** bırakıldı; Ö4 S1'in tam tasarımı MD-4 ile ekranlar yenilenirken ele alınacak.
