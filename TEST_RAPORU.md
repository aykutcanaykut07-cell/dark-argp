# Sürüm ve test raporu

Güncel yayın: v0.1.2 (ön sürüm). Gerçek cihazda **test edilmedi**.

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

## İkinci derleme: v0.1.2 (27.12.2026)
https://github.com/aykutcanaykut07-cell/dark-argp/releases/tag/v0.1.2

| Kontrol | Sonuç |
|---|---|
| Otomatik testler (17) ve ekransız duman testi | Geçti |
| Android APK derlemesi | Oluştu, 25,9 MB |
| İmza sertifikası | Proje anahtarıyla eşleşiyor (SHA-256 502c7ffd…) |
| APK içeriği | Arşiv sağlam, yalnız arm64, paket adı doğru, test dosyası yok |
| Windows ZIP | Yayımlandı, 37,5 MB, çalıştırılmadı |

## Yapılmayan kontroller

| Kontrol | Neden |
|---|---|
| Galaxy A16: kurulum, menü, ayar kalıcılığı, güncelleme, 10 dk FPS | Kullanıcı testi bekleniyor |
| Grafiklerin görsel denetimi | Ekranlı çalıştırma yapılmadı |
| Windows testi | Bilgisayarda çalıştırılmadı |
