# Test Raporu: MD-2 Sahte robot sunucusu (PR #1)

- **Test eden:** Tester rolü (Developer'dan ayrı alt ajan)
- **Test edilen commit:** `c0d2556` + Tester'ın eklediği `tools/mock_robot/test_acceptance.py`
- **Ortam:** Linux, Python 3, websockets 17.4, pytest
- **Komut:** `cd tools/mock_robot && python3 -m pytest -v`
- **Sonuç:** **16/16 geçti** (8 Developer testi + 8 Tester testi), süre 42,2 s
- **Karar:** Üç kabul kriteri de geçti. Manuel adım: telefondan bağlantı (aşağıda) gerçek cihazda Sena tarafından MD-3 ile birlikte doğrulanacak.

## Kriter → test → sonuç

| Kabul kriteri | Test(ler) | Sonuç | Kanıt |
|---|---|---|---|
| 1a. `hello` protokole uygun | `test_hello_then_telemetry_matches_protocol` | Geçti | `{"type":"hello","robot_id":"mock-robot","fw":"mock-1.0","proto":"0.1"}` |
| 1b. 1 Hz `telemetry`, alanlar v0.1 ile aynı | `test_hello_then_telemetry_matches_protocol`, `test_default_rate_is_one_hz` | Geçti | Alan kümesi birebir; `seq` 1,2,3; ölçülen ortalama periyot 0,9–1,1 s aralığında |
| 1c. `ping` → aynı `t_ms` ile `pong` | `test_ping_gets_pong_with_same_timestamp`, `test_server_survives_client_garbage` | Geçti | `{"type":"pong","t_ms":42}` çöp mesajlardan sonra da geliyor |
| 2a. Senaryo komut satırından seçilir | `test_cli_rejects_unknown_scenario_and_lists_five`, `test_cli_single_command_listens_on_all_interfaces` | Geçti | `--list` tam 5 senaryo; bilinmeyen senaryoda çıkış kodu 2; `--scenario normal` ile alt süreç çalışıyor |
| 2b. Normal | `test_hello_then_telemetry_matches_protocol` | Geçti | `state=balancing`, küçük eğim |
| 2c. 3 s kopma | `test_dropout_over_socket_has_gap_over_two_seconds_at_1hz` (gerçek soket, 1 Hz, 17 s) + `test_dropout_silence_window_is_three_seconds_every_fifteen` | Geçti (not ile) | `longest telemetry gap at 1 Hz: 4.00 s, seq 12 -> 16`; diğer tüm boşluklar < 1,2 s. Boşluk 2 s kuralını aşıyor ve sonra akış kendiliğinden dönüyor. **Not:** fiilî boşluk 3 s değil 4 s (bkz. inceleme Ö1). |
| 2d. Bozuk JSON | `test_malformed_over_socket_sends_bad_and_partial_and_keeps_going`, `test_malformed_scenario_emits_bad_and_partial_messages` | Geçti | Gerçek sokette ≥3 ayrıştırılamayan, ≥1 eksik alanlı, ≥8 geçerli mesaj; bağlantı bozuk mesajlardan sonra açık kalıyor |
| 2e. Şarj başlangıcı | `test_charging_over_socket`, `test_charging_scenario_switches_charging_flag` | Geçti | Gerçek sokette `idle → docking → charging`; `charging=true` olduktan sonra hep true |
| 2f. Yüksek eğim / düşme | `test_fall_over_socket`, `test_fall_scenario_reaches_fallen` | Geçti | Eğim monoton artıyor, son mesaj `tilt_deg=60.0`, `state=fallen` |
| 3a. Tek komutla çalışır | `test_cli_single_command_listens_on_all_interfaces` | Geçti | `python mock_robot.py --port <p>` → `listening on ws://0.0.0.0:<p>/telemetry` |
| 3b. Telefon aynı ağdan bağlanabilir | `test_cli_single_command_listens_on_all_interfaces` (loopback olmayan adres üzerinden bağlanma), `test_two_clients_are_served_independently` | Geçti (otomatik kısım) | Makinenin ağ adresinden bağlanan istemci `hello` + `telemetry` aldı; iki istemci aynı anda hizmet alıyor. Gerçek telefonla deneme aşağıdaki manuel adımda. |

## Ek sağlamlık testleri

| Durum | Test | Sonuç |
|---|---|---|
| İstemci ikili veri, bozuk JSON, JSON dizi, `null`, `t_ms`'siz ping, hareket komutu, 10 kB çöp gönderir | `test_server_survives_client_garbage` | Geçti — bağlantı açık kalır, telemetri sürer, sonraki geçerli ping'e `pong` gelir, yeni istemci `hello` alır |
| Yanlış yol (`/other`) | `test_wrong_path_is_rejected` | Geçti — bağlantı kapatılıyor |

## Manuel adım (Sena, MD-3 ile birlikte)

1. Bilgisayarda `pip install -r tools/mock_robot/requirements.txt`, sonra `python tools/mock_robot/mock_robot.py`.
2. Telefonu bilgisayarla aynı Wi-Fi'a bağla; uygulamada adres olarak bilgisayarın yerel IP'sini gir.
3. Bağlantı "Bağlı" görünmeli ve veri 1 Hz gelmeli. (Bağlanamıyorsa bilgisayarın güvenlik duvarında 8765 portuna izin ver.)

## Açılan hata

Yok. 4 s boşluk kriteri bozmuyor; inceleme önerisi Ö1 olarak kaydedildi.
