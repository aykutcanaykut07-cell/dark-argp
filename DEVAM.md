# DEVAM: Dark ARPG proje durumu

Son güncelleme: 27 Aralık 2026.
Aşama 1 ve 2 kapandı. **Aşama 3 devam ediyor:** v0.2.19 A16'da Düşük profilde denendi (30,0 FPS, takılma yok); Orta profil ölçümü açık. Aşama 4 onaysız başlamaz.

## Depo ve sürüm
- github.com/aykutcanaykut07-cell/dark-argp (adı "argp", herkese açık)
- Güncel yayın: v0.2.19 (APK + Windows ZIP + ekran görüntüleri)

## Hareket (kullanıcı kararı)
"Koş + Depar": az itiş 1,8 yürüyüş, tam itiş 4,0 koşu, Koş açıkken 5,4 depar (m/sn).
Yürü + Koş seçeneği denendi, beğenilmedi, kaldırıldı.
Ölçülen doğal klip hızları: Walk 1,06, Jog 5,85, Sprint 8,87 m/sn.

## Aşama 2'de yapılanlar
- Hareket alanı (`scenes/game.tscn`): yürüme, koşma, hızlı koşu, duvar ve sütun çarpışması
- Takip kamerası, iki parmakla ve fare tekerleğiyle yakınlaştırma
- Joystick + "Koş" düğmesi; PC'de WASD/oklar, Shift, Esc
- CC0 animasyonlu manken (Aşama 3'te korucu ile değiştirildi)
- Ortak zindan parçaları `scripts/world/dungeon_kit.gd` (grafik testi de kullanır)
- CI: 24 birim kontrolü, dokunma olaylarıyla hareket denetimi, ekran görüntüsü

## Aşama 2'den açık kalanlar
- Ara sıra takılma olabilir (en yavaş %1: 19,7 FPS); nedeni incelenmedi.
- Windows'ta klavye/fare hiç denenmedi.
- Silah yok (Aşama 4).

## Aşama 3'te yapılanlar (v0.2.15)
- PBR taş kaplamalar (zemin, duvar, sütun): `assets/textures/KAYNAK.md` (Poly Haven, CC0)
- Uzak duvarlar yüksek (payanda, sancak, sarmaşık), yakın duvarlar alçak; sekizgen sütunlar
- Gölgelendiricili meşale alevi ve ışık halesi; sandıklar, moloz
- Meşaleler sütun ve uzak duvarlara dağıtıldı; ışık sayısı profil başına aynı (4/6/8)
- Eşyalar: `assets/props/KAYNAK.md` (Quaternius, CC0)

## Aşama 3'te açık kalanlar
- Görünüm ve ısınma için kullanıcı yorumu bekleniyor.
- Karakter: kullanıcı ücretsiz Quaternius korucusunu seçti (`assets/characters/ranger/KAYNAK.md`); gerçekçi model ileride konuşulabilir.
- Takılmaların nedeni belli değil; v0.2.17 raporundaki dağılım bekleniyor.
- Sütun arkasında kalan karakter görünmeyebilir.
- Yağmur/kar yok (mekân kapalı zindan); açık alan yapılınca eklenecek.
- Grafik testi sahnesi de yeni odayı kullanır; eski FPS değerleriyle birebir karşılaştırılamaz.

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
