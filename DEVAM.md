# DEVAM: Dark ARPG proje durumu

Son güncelleme: 27 Aralık 2026. Aşama 1 devam ediyor, **tamamlanmadı**.

## Kaldığımız yer
Depo: github.com/aykutcanaykut07-cell/dark-argp (adı "argp", herkese açık).
v0.1.2 A16'da çalıştı ama Orta profilde ortalama 22,5 FPS (hedef 30).
v0.1.3 yayımlandı (iyileştirme + teşhis testi); telefonda henüz denenmedi.
Aşama 1 **tamamlanmadı**.

## Sıradaki işlem
1. Kullanıcı: v0.1.3'ü üstüne kurup teşhis testini çalıştırmak, raporu göndermek.
2. Ölçüme göre iyileştirmek; görünümü etkileyen bir ödün gerekirse kullanıcıya sormak.
3. Ayar kalıcılığı ve 10 dakikalık testi doğrulamak, Aşama 1 raporu, Aşama 2 onayı.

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
