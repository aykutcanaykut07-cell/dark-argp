# DEVAM: Dark ARPG proje durumu

Son güncelleme: 27 Aralık 2026.
Aşama 1 kapandı. Aşama 2'de hareket ayarı sürüyor; **kullanıcının stil seçimi bekleniyor.** Aşama 3 başlamadı.

## Depo ve sürüm
- github.com/aykutcanaykut07-cell/dark-argp (adı "argp", herkese açık)
- Güncel yayın: v0.2.10 (APK + Windows ZIP + ekran görüntüleri)

## Hareket geri bildirimi
v0.2.8: kontroller rahat, ayak kayması yok, koşu hızlıydı.
Sonra: tam itiş (Koş kapalı) yavaş geldi; yürüyüş ve koşu daha çok ayrışsın istendi.
v0.2.10: "Stil" düğmesi iki seçenek sunar (tercih kaydedilir):
- Yürü + Koş (varsayılan): tam itiş 2,6 yürüyüş, Koş 5,4 koşu
- Koş + Depar: tam itiş 4,0 koşu, Koş 5,4 depar
Ölçülen doğal klip hızları: Walk 1,06, Jog 5,85, Sprint 8,87 m/sn.
Bu yüzden 3 m/sn üstünde yürüyüş animasyonu inandırıcı olmuyor.
"Yürü + Koş" tam itişinde hafif ayak kayması beklenir (hız sınırlandı).

## Aşama 2'de yapılanlar
- Hareket alanı (`scenes/game.tscn`): yürüme, koşma, hızlı koşu, duvar ve sütun çarpışması
- Takip kamerası, iki parmakla ve fare tekerleğiyle yakınlaştırma
- Joystick + "Koş" düğmesi; PC'de WASD/oklar, Shift, Esc
- CC0 animasyonlu manken (`assets/characters/mannequin/KAYNAK.md`)
- Ortak zindan parçaları `scripts/world/dungeon_kit.gd` (grafik testi de kullanır)
- CI: 24 birim kontrolü, dokunma olaylarıyla hareket denetimi, ekran görüntüsü

## Aşama 2'den açık kalanlar
- Hareket stili seçilmedi.
- Ara sıra takılma olabilir (en yavaş %1: 19,7 FPS); nedeni incelenmedi.
- Windows'ta klavye/fare hiç denenmedi.
- Manken geçici: zırh, yüz, silah yok.

## Aşama 3 (onaydan sonra): grafik altyapısı, ışık, çevre
- Lisansı uygun PBR taş dokuları; zemin, duvar, sütun ve sahne eşyaları
- Meşale alevi, atmosfer ve ışık düzeni (A16 bütçesinde)
- Takılmaların ölçülmesi
- Zırhlı karakter görünümü için model kaynağına karar
- Her adımda A16'da FPS ölçümü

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
