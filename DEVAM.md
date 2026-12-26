# DEVAM: Dark ARPG proje durumu

Son güncelleme: 27 Aralık 2026. Aşama 1 devam ediyor, **tamamlanmadı**.

## Kaldığımız yer
Depo: github.com/aykutcanaykut07-cell/dark-argp (adı "argp", herkese açık).
Gizli değerler eklendi. v0.1.2 APK ve Windows ZIP yayımlandı.
Telefonda henüz test edilmedi. Aşama 1 **tamamlanmadı**.

## Sıradaki işlem
1. Kullanıcı: A16'da kurulum ve test (KURULUM.md 4 ve 6).
2. Sorunları düzeltmek; güncellemenin üstüne kurulduğunu yeni sürümle doğrulamak.
3. Aşama 1 raporu, ardından Aşama 2 için onay.

## Kararlar
- Godot 4.8, GDScript. Android (Mobile renderer, arm64) + Windows (Forward+).
- Hedef cihaz: Samsung Galaxy A16 4G, 6 GB RAM.
- APK, GitHub Actions ile derlenir. Gizli depo önerildi; kullanıcı açık kalmasını seçti (27.12.2026). Satın alınan modeller eklenmeden önce bu yeniden konuşulmalı.
- Her aşama sonunda durulur; onaysız sonraki aşamaya geçilmez.
- Kalite sessizce düşürülmez; ölçüm gösterilip karar kullanıcıya bırakılır.
- Kullanıcı isteği (27.12.2026): telefonda oynanabilir sürüm unutulmayacak; mümkün olur olmaz, en geç tüm aşamaların sonunda teslim edilecek.
- Kullanıcı sıradaki adımları onayladı (27.12.2026); GitHub bağlantısı bekleniyor.

## Durum
Kod derleniyor ve otomatik testlerden geçiyor (ayrıntı: TEST_RAPORU.md).
Menü ve grafik testi henüz hiçbir ekranda denenmedi.

## Bekleyenler
- Windows bilgisayar durumu kullanıcıdan gelecek.

## Eksik (sonraki aşamalar)
Karakter hareketi ve kamera (Aşama 2), grafik altyapısı (3), savaş (4), sonrası.
Bu sürümde oynanış, gerçek karakter modeli ve ses yoktur.

## İmza anahtarı
Anahtar depoya KONMAZ. Alias: `arpg`. Kaybolursa güncelleme kurulamaz, kayıtlar gider.
