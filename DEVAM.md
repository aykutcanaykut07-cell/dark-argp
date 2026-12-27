# DEVAM: Dark ARPG proje durumu

Son güncelleme: 27 Aralık 2026.
Aşama 1'in performans hedefi tuttu. **Kapanış için kullanıcı onayı bekleniyor.** Aşama 2 başlamadı.

## Depo ve sürüm
- github.com/aykutcanaykut07-cell/dark-argp (adı "argp", herkese açık)
- Güncel yayın: v0.1.5 (APK + Windows ZIP)

## Aşama 1'de tamamlananlar
- Godot 4.8 proje iskeleti, ayarlar, günlük, yedekli kayıt
- Dokunmatik ana menü, üç grafik profili, kare sınırı
- Grafik yük testi, rapor, görünüm karşılaştırması
- GitHub Actions: testler, imzalı APK, Windows derlemesi, yayın

## Test sonucu (ayrıntı: TEST_RAPORU.md)
A16, Orta profil, 30 FPS sınırı, 614 sn: her dakika 30,0 FPS, en yavaş %1: 25,7.

## Açık kalanlar
- Güncellemede ayarların korunduğu kullanıcıdan açıkça doğrulanmadı.
- Isınma ve gözle görülen takılma bildirilmedi.
- Windows sürümü derlendi ama hiçbir bilgisayarda çalıştırılmadı.
- Yüksek ve Düşük profiller A16'da ölçülmedi.
- Kayıt sistemi otomatik testten geçti; oyun kaydı henüz yok.
- Modeller yer tutucu; iskelet animasyonu yükü ölçülmedi.

## Sıradaki: Aşama 2 (onaydan sonra)
1. Dokunmatik joystick; PC'de klavye ve fare
2. Karakterin yürümesi, koşması ve çarpışma
3. Karakteri izleyen kamera ve yakınlaştırma
4. İskelet animasyonlu karakter modeli (lisansı uygun paket gerekir)
5. A16'da yeniden FPS ölçümü

## Kararlar
- Godot 4.8, GDScript. Android (Mobile renderer, arm64) + Windows (Forward+).
- Hedef cihaz: Samsung Galaxy A16 4G, 6 GB RAM.
- Orta profilde meşale gölgesi kapalı (kullanıcı seçimi: C). Android `swappy_mode=0`.
- Gizli depo önerildi; kullanıcı açık kalmasını seçti. Satın alınan model eklenmeden önce yeniden konuşulmalı.
- Her aşama sonunda durulur; onaysız sonraki aşamaya geçilmez.
- Kalite sessizce düşürülmez; ölçüm gösterilip karar kullanıcıya bırakılır.
- Telefonda oynanabilir sürüm mümkün olur olmaz, en geç tüm aşamaların sonunda teslim edilecek.
- Windows bilgisayar durumu kullanıcıdan gelecek.

## İmza anahtarı
Anahtar depoya KONMAZ. Alias: `arpg`. Kaybolursa güncelleme kurulamaz, kayıtlar gider.
