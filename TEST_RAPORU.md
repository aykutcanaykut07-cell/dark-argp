# Sürüm ve test raporu

Güncel yayın: v0.1.3 (ön sürüm). Gerçek cihazda henüz **test edilmedi** (v0.1.2 kısmen denendi).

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

## Galaxy A16, v0.1.2 (27.12.2026, kullanıcının ekran görüntüsü)

| Kontrol | Sonuç |
|---|---|
| Kurulum ve açılış | Test sahnesi çalışıyor |
| Test ekranındaki düğmeler ve yazılar | Ekrana sığıyor |
| FPS, Orta profil, 03:14 anında | **Hedefin altında**: ortalama 22,5, en yavaş %1 18,5 (hedef ≥30) |
| Görüntü belleği | 164 MB |
| Bellek (RAM) göstergesi | **Hata**: "ölçülemiyor" |

## v0.1.3 değişiklikleri
- Zeminde üç yönlü doku kaplama kaldırıldı; ay gölgesi iki bölme, 40 m mesafe.
- Android bellek sorgusu değiştirildi; GPU/CPU süresi ve 90 sn teşhis testi eklendi.
- Derleme, 17 test ve ekransız duman testi (teşhis akışı dahil) geçti; APK aynı anahtarla imzalandı.
- FPS ve bellek düzeltmesinin telefonda işe yarayıp yaramadığı **henüz bilinmiyor**.

## Yapılmayan kontroller

| Kontrol | Neden |
|---|---|
| A16: v0.1.3 güncellemesi (üstüne kurulum), bellek, teşhis raporu | Kullanıcı testi bekleniyor |
| A16: ayar kalıcılığı, menü düğmeleri, 10 dakikalık test | Henüz bildirilmedi |
| Windows testi | Bilgisayarda çalıştırılmadı |
