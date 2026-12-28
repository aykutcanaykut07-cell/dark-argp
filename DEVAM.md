# DEVAM: Dark ARPG proje durumu

Son güncelleme: 28 Aralık 2026.
Aşama 1, 2 ve 3 kapandı. **Aşama 4 onaylandı (28.12). v0.2.26'da sık takılma büyük ölçüde giderildi (40 ms üstü: dakikada 31 → 7). Kullanıcının kapatma kararı bekleniyor.**
Aşama 5 onaysız başlamaz.

## Depo ve sürüm
- github.com/aykutcanaykut07-cell/dark-argp (adı "argp", herkese açık)
- Güncel yayın: v0.2.27 (APK + Windows ZIP + ekran görüntüleri)
- A16'da ölçülen son sürüm: v0.2.19 (Orta: 30,0 FPS, en yavaş %1 28,3)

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
- Kullanıcı görünümü "idare eder" buldu (Düşük profilde); Orta profil yorumu yok. Görsel hedefin altında.
- Orta profilde 5 dakikadan uzun ısınma ve Yüksek profil ölçülmedi.
- Plaka zırh yok: korucu deri kıyafetli.
- Karakter: kullanıcı ücretsiz Quaternius korucusunu seçti (`assets/characters/ranger/KAYNAK.md`); gerçekçi model ileride konuşulabilir.
- Eski takılmanın nedeni belirlenemedi; v0.2.19 Orta oturumunda (140 sn) görülmedi.
- Sütun arkasında kalan karakter görünmeyebilir.
- Yağmur/kar yok (mekân kapalı zindan); açık alan yapılınca eklenecek.
- Grafik testi sahnesi de yeni odayı kullanır; eski FPS değerleriyle birebir karşılaştırılamaz.

## Aşama 4'te yapılanlar (v0.2.24)
- Kurallar: `scripts/combat/` (sayılar `combat_rules.gd`, durum makinesi `fighter.gd`, animasyon `combat_animator.gd`)
- Kılıç (`assets/weapons/KAYNAK.md`, CC0), savuruş izi, kıvılcım, hasar yazısı, vuruş duraklaması, kamera sarsıntısı
- 3 vuruşlu hafif kombo, ağır saldırı, yuvarlanma, blok, karşı savunma + karşı saldırı, kritik, dayanıklılık, yenilme ve yeniden doğuş
- Antrenman hedefi (`scripts/game/dummy.gd`): yerinde durur, belli aralıkla vurur. Yapay zekâ değildir.
- Dokunmatik: Saldır (basılı tutulunca kombo), Ağır, Yuvarlan, Blok, Koş. PC: sol/sağ tık, J/K, Boşluk, Q
- CI: 56 birim kontrolü; dokunma olaylarıyla savaş denetimi; savaş ekran görüntüleri

## Aşama 4'te açık kalanlar
- Birkaç çok uzun kare (206 ms'ye kadar) sürüyor; v0.2.27 raporu anını yazıyor.
- Bellek 645 → 880 MB okundu; sızıntı olup olmadığı bilinmiyor (düşman eklemeden bakılmalı).
- GPU süresi arttı (25,3 → 30,8 ms anlık, bütçe 33); ortalaması ölçülecek. Kalite düşürülmedi.
- Düğme yerleşimi, savaş hissi ve ısınma hakkında kullanıcı yorumu yok.
- Ses yok.
- Elementel hasar ve durum etkileri Aşama 6'ya bırakıldı; boss Aşama 8'de.
- Kalkan yok (kılıçla blok).
- Fare/klavye ile saldırı ve düğmeyi basılı tutma otomatik denetimde yok.
- Kaçınmanın hasar engellemesi yalnız birim testinde denendi, sahne içinde değil.

## Aşama 5 (onaydan sonra)
- Düşman yapay zekâsı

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
