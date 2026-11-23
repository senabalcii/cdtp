# İnceleme: MD-2 Sahte robot sunucusu (PR #1)

- **İnceleyen:** Reviewer rolü (Developer'dan ayrı alt ajan)
- **İncelenen commit:** `c0d2556`
- **Kapsam:** `tools/mock_robot/` (mock_robot.py, test_mock_robot.py, README.md, requirements.txt), `.github/workflows/mock-robot.yml`, `.gitignore`, `docs/backlog.md` (yalnız durum satırı)
- **Karar:** **Onay** — zorunlu bulgu yok. Öneriler aşağıda; Ö1'in MD-3 başlamadan düzeltilmesi tavsiye edilir.

## Kontrol listesi

| # | Madde | Sonuç |
|---|---|---|
| 1 | Kapsam | PR yalnız MD-2'yi içeriyor. Üç kabul kriterinin üçü de koda karşılık geliyor (`hello`/telemetri/`pong`; `--scenario` ile 5 senaryo; `0.0.0.0:8765` varsayılanı). |
| 2 | Şartname sadakati | Mesaj biçimleri `docs/protocol.md` v0.1 ile birebir (alan adları, tipler, `state` enum'u, yol `/telemetry`, port 8765). `spec_config.dart` kuralı uygulama kodu içindir; mock bir geliştirme aracı olduğundan buradaki 1 s / 3 s / 15 s değerleri bulgu sayılmadı. Ancak 3 s kopma fiilen 4 s oluyor (Ö1). |
| 3 | Değiştirilemez kayıt | İlgisiz (kayıt tutulmuyor). |
| 4 | Hata durumları | İstemci çöp/ikili/bozuk JSON gönderdiğinde sunucu ayakta kalıyor; yanlış yol 1008 ile kapatılıyor; istemci kopunca döngü temiz bitiyor. |
| 5 | Mimari | Durum (`RobotState`), kodlama (`encode`), zamanlama (`is_silent`) ve ağ (`make_handler`) ayrık; saf fonksiyonlar test edilebilir. |
| 6 | Testler | 8 test; protokol biçimi, 1 Hz, ping/pong, yol reddi ve senaryo mantığı doğrulanıyor. Senaryoların çoğu yalnız birim düzeyinde test edilmiş; gerçek soket üzerinden kopma süresi ölçülmemiş (Tester bu açığı kapattı, bkz. `docs/test-reports/MD-2.md`). |
| 7 | Okunabilirlik | İyi; docstring'ler ve README açık. |
| 8 | Güvenlik | Gömülü IP/şifre yok. `0.0.0.0`'a bağlanma telefonun erişimi için gerekli ve README'de belirtilmiş. Gelen veri yalnız `ping` için okunuyor; hareket komutu kabul edilmiyor (şartname 5.1 ile uyumlu). |

## Zorunlu bulgular

Yok.

## Öneriler

**Ö1 — `dropout` senaryosunda gerçek boşluk 3 s değil 4 s** (`tools/mock_robot/mock_robot.py:29`, `:92`, `:128-132`; `README.md` senaryo tablosu)
Sessizlik penceresi `t % 15 ∈ [12, 15)` ama telemetri 1 s'de bir örneklendiği için t≈12, 13, 14'teki üç mesaj düşüyor; son mesaj t≈11'de, sonraki t≈15'te geliyor. Tester ölçümü: 1 Hz'de en uzun boşluk **4,00 s** (seq 12 → 16). Kabul kriteri ve README "3 s kopma" diyor. 2 s kopma kuralını sınamak için hâlâ yeterli olduğundan zorunlu yapılmadı, ama MD-3'te "Koptu → Bağlı" süreleri ölçülürken yanıltıcı olur. Öneri: pencereyi `[12, 14)` yapmak (iki mesaj düşer → ~3 s boşluk) ya da sessizliği "N mesaj atla" olarak tanımlamak; README'yi gerçek boşlukla eşleştirmek.

**Ö2 — Robot durumu bağlantı başına sıfırlanıyor** (`mock_robot.py:123`, `:79`)
Her yeni bağlantıda `seq` 1'den, `t_ms` 0'dan, pil %82'den, senaryo saati baştan başlıyor. Protokolde `t_ms` "robotun açılıştan beri" süresi; gerçek robotta uygulama yeniden bağlandığında `seq`/`t_ms` devam eder. MD-3'teki "kayıp `seq` sayısı" ve otomatik yeniden bağlanma bu farktan etkilenir (yeniden bağlanınca `seq` geri gider). Öneri: `RobotState`'i sunucu düzeyinde tutmak (veya `--reset-on-connect` gibi bir seçenekle iki davranışı da sunmak).

**Ö3 — Kopma sırasında `pong` gelmeye devam ediyor** (`mock_robot.py:107-115`, `:130`)
`dropout` yalnız telemetriyi susturuyor; okuyucu görev ping'lere cevap vermeyi sürdürüyor. Protokolün kopma kuralı "son telemetriden itibaren" tanımlı olduğundan doğru, ama Wi-Fi kaybını taklit etmek isteyen bir senaryo için `pong`'un da susması daha gerçekçi olur. README'de bu davranışın belirtilmesi yeterli.

**Ö4 — Periyot kayması** (`mock_robot.py:127-132`)
`sleep(period)` gönderimden sonra çağrıldığı için gerçek periyot `period + işlem süresi`; uzun koşularda faz kayar. Mutlak zamanlamayla (`next_t += period`) düzeltilebilir. Etkisi çok küçük (ölçülen ortalama 1,00 s).

**Ö5 — Okuyucu görevin istisnası alınmıyor** (`mock_robot.py:125`, `:136`)
`pong` gönderilirken bağlantı koparsa `handle_incoming` içindeki `ConnectionClosed` hiç beklenmediği için "Task exception was never retrieved" uyarısı basılabilir. `try/except websockets.ConnectionClosed` ile sarmak yeterli.

**Ö6 — Yanlış yol el sıkışmadan sonra reddediliyor** (`mock_robot.py:120-122`)
İşlevsel olarak sorun değil; `serve(..., process_request=...)` ile HTTP 404 dönmek, uygulamada "yanlış adres" hatasını ayırt etmeyi kolaylaştırır.

**Ö7 — Zamana bağlı test** (`test_mock_robot.py:54-64`)
0,9–1,1 s aralığı yoğun CI makinesinde nadiren titreyebilir; şimdilik kabul edilebilir.

## Developer yanıtı (düzeltmeler)
- **Ö1 giderildi:** Kopma penceresi `[12, 14)` s yapıldı; 1 Hz'de iki mesaj atlanır, mesajlar arası boşluk tam 3 s. Birim testi ve kabul testi (`2.5 < boşluk < 3.5`) buna göre güncellendi.
- **Ö2 giderildi:** Sunucu başına tek bir `MockRobot`; `seq`, `t_ms`, pil ve senaryo saati yeniden bağlanmada sürer. Yeni test: `test_robot_clock_and_seq_continue_across_reconnects`.
- **Ö4 giderildi:** Telemetri mutlak saate göre zamanlanıyor, periyot kaymıyor.
- **Ö5 giderildi:** `pong` gönderirken bağlantı kapanırsa hata yakalanıyor.
- Ö3, Ö6, Ö7: bilinçli olarak bırakıldı (etkisi düşük).
- Sonuç: 17/17 test geçti.

## Yeniden doğrulama (23.11.2026, bağımsız Reviewer/Tester, `main` @ `12eed32`)

| Düzeltme | Kanıt | Sonuç |
|---|---|---|
| Ö1 kopma penceresi `[12, 14)` | `mock_robot.py:90-96` `12.0 <= (t % 15.0) < 14.0`; tick'ler t ≈ k + δ (δ > 0, üretici `started_at`'tan sonra başlıyor) → t=12, 13 susar, boşluk 11 → 14 = 3 s. Birim testi `test_dropout_skips_two_messages_per_cycle_for_a_three_second_gap` (max boşluk 3, döngü başına 1), soket testi `test_dropout_over_socket_has_gap_over_two_seconds_at_1hz` (`2.5 < boşluk < 3.5`, 1 Hz). README ve `SCENARIOS` metni güncel. | ✓ |
| Ö2 durum yeniden bağlanmada sürer | `MockRobot` sınıfı (`:125-170`), `make_handler` sunucu başına tek örnek; üretici görev istemci yokken de tick atıyor → yeniden bağlanınca `seq` atlaması görünür (gerçek robot gibi). Test `test_robot_clock_and_seq_continue_across_reconnects` (`seq` ve `t_ms` artıyor). | ✓ |
| Ö4 mutlak zamanlama | `_produce` `next_at += period_s`, `sleep(max(0, next_at − now))` (`:146-156`). | ✓ |
| Ö5 `pong` gönderiminde `ConnectionClosed` | `handle_incoming` içinde `try/except websockets.ConnectionClosed` (`:119-122`); handler da ayrıca yakalıyor. | ✓ |
| Ö3, Ö6, Ö7 bilinçli bırakıldı | Etkisi düşük, kabul. | — |

**Test koşusu:** `cd tools/mock_robot && timeout 300 python3 -m pytest -q` → **17 passed in 41.5 s**. `python3 -X dev` ile birim testleri tekrar koşuldu: "Task was destroyed" / "never retrieved" uyarısı yok. CI (`mock-robot` işi) MD-2 birleşme commit'i `6542038`'de **success**.

**Yeni küçük notlar (engellemez):**
- `test_acceptance.py:148` adı/yorumu "served independently" diyor; artık iki istemci **aynı** robotu paylaşıyor. Ad `test_two_clients_share_one_robot` yapılıp iki istemcinin aynı `seq`'i gördüğü doğrulanabilir.
- Üretici görev (`_produce`) sunucu kapanınca iptal edilmiyor; CLI'de sorun değil, testlerde `asyncio.run` kapanışı görevi iptal ediyor. Uzun ömürlü gömülü kullanımda `serve` kapanışında `task.cancel()` eklenebilir.
- Bir tick bir periyottan fazla gecikirse `max(0, …)` ile kaçırılan mesajlar art arda gönderilir (patlama). Mock için kabul edilebilir.

**Sonuç:** Developer yanıtındaki dört düzeltmenin dördü de kodda ve testte doğrulandı. MD-2 `Bitti` durumu geçerli.
