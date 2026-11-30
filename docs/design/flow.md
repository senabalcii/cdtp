# Ekran Akışı

Durum: **Revizyon 5** – kriterler v2.1 (inceleme bulguları + Sena kararları), dokunma alanları ≥ 48 dp. Rev 3 Sena tarafından onaylandı (23.11.2026).

Görsel taslak (Design canvas): https://claude.ai/artifact/Tt9d8sLuVkSqMn7bFPdNHw

```
[S1b Bağlantı ayarları] ──kaydet──▶ [S1 Bağlantı] ──bağlandı──▶ [S2 Ana Panel / Görev Seçimi] ──Kalibre et──▶ [S3 Kalibrasyon] ──▶ S2
                                   │
                                   ├──Geçme kriterleri──▶ [S2b Görev Kriterleri] ──Bu görevle başlat──▶ S4
                                   ├──Görev seç + Testi Başlat──▶ [S4 Canlı Test]
                                   │                                   │
                                   │                     Testi Bitir (basılı tut)
                                   │                     veya otomatik bitiş
                                   │                                   ▼
                                   │              [S5 Kutu Durumu – yalnız kutu etiketi görünmediyse]
                                   │                                   │ seçim (zorunlu)
                                   │                                   ▼
                                   │                            [S6 Sonuç Raporu] ──Yeni test──▶ S2
                                   │
                                   └──Geçmiş──▶ [S7 Geçmiş] ──▶ S6 (salt okunur)
```

- Bağlantı koparsa hangi ekranda olursa olsun üstte kırmızı **bağlantı şeridi** çıkar; S1'e otomatik dönülmez (test sürüyorsa kayıt devam eder, kopma kayda yazılır).
- S4'te geri tuşu ve sistem geri hareketi devre dışı; çıkmanın tek yolu "Testi Bitir".
- S5 yalnız kutu etiketi 2 s'den uzun görünmediyse açılır; açıldıysa atlanamaz.
- S6'da düzenleme düğmesi yoktur.

## Ekranlar ve backlog bağlantısı

| Ekran | Dosya | Backlog |
|---|---|---|
| S1 Bağlantı | `screens/s1-connection.md` | MD-3 |
| S1b Bağlantı ayarları | `screens/s1b-connection-settings.md` | MD-17 |
| S2 Ana Panel / Görev Seçimi | `screens/s2-dashboard.md` | MD-4, MD-5 |
| S2b Görev Kriterleri | `screens/s2b-task-criteria.md` | MD-5, MD-10 |
| S3 Kalibrasyon | `screens/s3-calibration.md` | MD-7 |
| S4 Canlı Test | `screens/s4-live-test.md` | MD-5, MD-6, MD-8, MD-9, MD-13 |
| S5 Yük Durumu | `screens/s5-payload.md` | MD-10 |
| S6 Sonuç Raporu | `screens/s6-result.md` | MD-10, MD-11, MD-12 |
| Görev kriterleri panosu | `../task-criteria.md` | MD-10 |
| S7 Geçmiş | `screens/s7-history.md` | MD-12, MD-14 |

## Yönlendirme
- Tüm ekranlar **dikey**.
- S4: **dikey**, koyu tema (Sena'nın kararı, 23.11.2026). Kamera önizlemesi üstte, sayaç ve canlı görev kriterleri altta.
