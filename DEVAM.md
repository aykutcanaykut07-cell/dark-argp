# DEVAM: Dark ARPG proje durumu

Son güncelleme: 27 Aralık 2026.
Aşama 1 kullanıcı onayıyla kapandı (30 FPS ayarı korundu, ısınma yok).
**Aşama 2 sürüyor:** v0.2.8 yayımlandı, telefon testi bekleniyor.

## Depo ve sürüm
- github.com/aykutcanaykut07-cell/dark-argp (adı "argp", herkese açık)
- Güncel yayın: v0.2.8 (APK + Windows ZIP + ekran görüntüleri)

## Aşama 2'de yapılanlar
- Hareket alanı (`scenes/game.tscn`): yürüme, koşma, hızlı koşu, duvar ve sütun çarpışması
- Takip kamerası, iki parmakla ve fare tekerleğiyle yakınlaştırma
- Joystick + "Koş" düğmesi; PC'de WASD/oklar, Shift, Esc
- CC0 animasyonlu manken (`assets/characters/mannequin/KAYNAK.md`)
- Ortak zindan parçaları `scripts/world/dungeon_kit.gd` (grafik testi de kullanır)
- CI: 24 birim kontrolü, dokunma olaylarıyla hareket denetimi, ekran görüntüsü

## Aşama 2'de kalanlar
- A16'da FPS ölçümü ve kontrol hissi
- Ayak kayması, koşu hızları ve kamera uzaklığının kullanıcı geri bildirimiyle ayarı
- Windows'ta klavye/fare hiç denenmedi
- Manken geçici: zırh, yüz, silah yok

## Aşama 1'de tamamlananlar
- Godot 4.8 proje iskeleti, ayarlar, günlük, yedekli kayıt
- Dokunmatik ana menü, üç grafik profili, kare sınırı
- Grafik yük testi, rapor, görünüm karşılaştırması
- GitHub Actions: testler, imzalı APK, Windows derlemesi, yayın

## Test sonucu (ayrıntı: TEST_RAPORU.md)
A16, Orta profil, 30 FPS sınırı, 614 sn: her dakika 30,0 FPS, en yavaş %1: 25,7.

## Aşama 1'den açık kalanlar
- Windows sürümü hiçbir bilgisayarda çalıştırılmadı.
- Düşük ve Yüksek profiller A16'da ölçülmedi.
- Kayıt sistemi otomatik testten geçti; oyun kaydı henüz yok.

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
