# Sürüm ve test raporu

Sürüm: 0.1.0 (kaynak). Henüz derlenmiş APK veya Windows dosyası **yok**.

## Yapılan kontroller

| Kontrol | Tarih | Sonuç |
|---|---|---|
| 16 dosyanın okunarak incelenmesi | 27.12.2026 | Yeni hata görülmedi (derleme yerine geçmez) |
| `res://` dosya yolları (17 referans) | 27.12.2026 | Eksik yok |
| Profil ayar anahtarları | 27.12.2026 | Üç profilde de var |
| Derleme dosyası: YAML okuma, 6 komut bloğunda `bash -n` | 27.12.2026 | Geçti |
| İmza anahtarı açılıyor, B64 metni anahtarla aynı | 27.12.2026 | Geçti |
| Sürüm/paket adı komutu (geçici kopyada) | 26.12.2026 | Geçti |

## Yapılmayan kontroller

| Kontrol | Neden |
|---|---|
| GDScript sözdizimi ve derleme | Godot ve gdtoolkit yok |
| Otomatik testler (`tests/run_tests.gd`) | Godot yok |
| Duman testi (`--smoke`) | Godot yok |
| APK ve Windows derlemesi | GitHub deposu bağlı değil |
| Godot indirme adresleri | İndirme denenmedi |
| Galaxy A16 testi | APK yok |
| Windows testi | Derleme ve bilgisayar yok |
