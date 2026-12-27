# DEVAM: Dark ARPG proje durumu

Son güncelleme: 27 Aralık 2026. Aşama 1 devam ediyor, **tamamlanmadı**.

## Kaldığımız yer
Depo: github.com/aykutcanaykut07-cell/dark-argp (adı "argp", herkese açık).
Kullanıcı görünüm C'yi seçti (Orta: meşale gölgesi yok). v0.1.5 yayımlandı.
Telefonda v0.1.5 henüz ölçülmedi. Aşama 1 **tamamlanmadı**.

## Sıradaki işlem
1. Kullanıcı: v0.1.5 ile 10 dakikalık test raporu ve ayar kalıcılığı.
2. 30 FPS tutmazsa ölçümü gösterip yeni seçenek sormak.
3. Tutarsa Aşama 1 raporu ve Aşama 2 onayı.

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
Grafik testi A16'da çalıştı (v0.1.2); ayrıntı TEST_RAPORU.md.

## Bekleyenler
- Windows bilgisayar durumu kullanıcıdan gelecek.

## Eksik (sonraki aşamalar)
Karakter hareketi ve kamera (Aşama 2), grafik altyapısı (3), savaş (4), sonrası.
Bu sürümde oynanış, gerçek karakter modeli ve ses yoktur.

## İmza anahtarı
Anahtar depoya KONMAZ. Alias: `arpg`. Kaybolursa güncelleme kurulamaz, kayıtlar gider.
