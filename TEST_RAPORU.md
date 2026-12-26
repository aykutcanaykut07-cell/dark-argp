# Sürüm ve test raporu

Sürüm: 0.1.0 (kaynak). Yayımlanmış APK veya Windows dosyası **yok**.

## Yapılan kontroller

| Kontrol | Tarih | Sonuç |
|---|---|---|
| 16 dosyanın okunarak incelenmesi | 27.12.2026 | Yeni hata görülmedi |
| `res://` dosya yolları (17 referans) | 27.12.2026 | Eksik yok |
| Profil ayar anahtarları | 27.12.2026 | Üç profilde de var |
| Derleme dosyası: YAML okuma, 6 komut bloğunda `bash -n` | 27.12.2026 | Geçti |
| İmza anahtarı açılıyor, B64 metni anahtarla aynı | 27.12.2026 | Geçti |
| Sürüm/paket adı komutu (geçici kopyada) | 26.12.2026 | Geçti |

## GitHub Actions, ilk derleme (27.12.2026, Godot 4.8 stable)
https://github.com/aykutcanaykut07-cell/dark-argp/actions/runs/52025369065

| Kontrol | Sonuç |
|---|---|
| İçe aktarma ve GDScript derlemesi | Betik/ayrıştırma hatası yok |
| Otomatik testler | 17 kontrol geçti |
| Duman testi (ekransız: menü → test sahnesi) | Geçti; görüntü çizilmedi, FPS ölçülmedi |
| Windows derlemesi | Dosya oluştu; çalıştırılmadı, yayımlanmadı |
| Android APK | Başarısız: imza gizli değerleri eklenmemiş |

## Yapılmayan kontroller

| Kontrol | Neden |
|---|---|
| APK derlemesi | Gizli değerler bekleniyor |
| Grafiklerin görsel denetimi | Ekranlı çalıştırma yapılmadı |
| Galaxy A16 testi | APK yok |
| Windows testi | Bilgisayarda çalıştırılmadı |
