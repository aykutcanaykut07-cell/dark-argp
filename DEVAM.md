# DEVAM: Dark ARPG proje durumu

Son güncelleme: 27 Aralık 2026. Aşama 1 devam ediyor, **tamamlanmadı**.

## Kaldığımız yer
Depo: github.com/aykutcanaykut07-cell/dark-argp (adı "argp", herkese açık).
Kod depoya gönderiliyor; derleme sonucu henüz bilinmiyor, APK yok.

## Sıradaki işlem
1. Derleme kaydını inceleyip hataları düzeltmek.
2. Kullanıcı: depoya ANDROID_KEYSTORE_B64 ve ANDROID_KEYSTORE_PASSWORD eklemek.

## Kararlar
- Godot 4.8, GDScript. Android (Mobile renderer, arm64) + Windows (Forward+).
- Hedef cihaz: Samsung Galaxy A16 4G, 6 GB RAM.
- APK, GitHub Actions ile derlenir. Gizli depo önerildi; kullanıcı açık kalmasını seçti (27.12.2026). Satın alınan modeller eklenmeden önce bu yeniden konuşulmalı.
- Her aşama sonunda durulur; onaysız sonraki aşamaya geçilmez.
- Kalite sessizce düşürülmez; ölçüm gösterilip karar kullanıcıya bırakılır.
- Kullanıcı isteği (27.12.2026): telefonda oynanabilir sürüm unutulmayacak; mümkün olur olmaz, en geç tüm aşamaların sonunda teslim edilecek.
- Kullanıcı sıradaki adımları onayladı (27.12.2026); GitHub bağlantısı bekleniyor.

## Yazıldı ama ÇALIŞTIRILMADI
Geliştirme ortamında Godot yok ve araç kurulumu kapalı. Hiçbir GDScript dosyası çalıştırılmadı.
Yapılan statik kontroller: TEST_RAPORU.md.
- Ayarlar, günlük, sürümlü + yedekli kayıt (`scripts/core/`)
- Dokunmatik ana menü (`scripts/ui/`)
- Grafik yük testi ve rapor (`scripts/bench/`)
- Otomatik testler (`tests/run_tests.gd`)
- Derleme dosyası (`.github/workflows/build.yml`)

## Bekleyenler
1. Kullanıcı: GitHub deposu, bağlantı, iki gizli değer (ANDROID_KEYSTORE_B64, ANDROID_KEYSTORE_PASSWORD).
2. Depoya gönderme, ilk derleme, hataların düzeltilmesi.
3. A16'da test: kurulum, menü, güncelleme, 10 dakikalık FPS raporu.
4. Windows bilgisayar durumu kullanıcıdan gelecek.

## Eksik (sonraki aşamalar)
Karakter hareketi ve kamera (Aşama 2), grafik altyapısı (3), savaş (4), sonrası.
Bu sürümde oynanış, gerçek karakter modeli ve ses yoktur.

## İmza anahtarı
Anahtar depoya KONMAZ. Alias: `arpg`. Kaybolursa güncelleme kurulamaz, kayıtlar gider.
