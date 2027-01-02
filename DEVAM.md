# DEVAM: Dark ARPG proje durumu

Son güncelleme: 2 Ocak 2027.
Aşama 1–4 kapandı (Aşama 4: kullanıcı "Aşama 4 tamam, 5'e geç", 28.12).
**Aşama 5 kapandı (kullanıcı: "Aşama 5 tamam", 28.12; son sürüm v0.2.33).**
**Aşama 6 onaylandı ("Onaylıyorum", 28.12) ve sürüyor: 6a ve 6b teslim edildi (v0.2.40), telefonda denenmedi.**
**Kontrol yenilemesi (v0.2.43): kullanıcı A16'da denedi, "Sorun yok sıradakine geç" (2.1).**
**6c teslim edildi (v0.2.44), telefonda denenmedi. Aşama 6 kullanıcı onayıyla kapanacak.**
Aşama 7 onaysız başlamaz.

## Depo ve sürüm
- github.com/aykutcanaykut07-cell/dark-argp (adı "argp", herkese açık)
- Güncel yayın: v0.2.44 (APK + Windows ZIP + ekran görüntüleri)
- A16'da ölçülen son sürüm: v0.2.43 (Orta, Avcı, 68 sn: 29,8 FPS, en yavaş %1 22,0, GPU 30,6 ms)

## Sıradaki işlem
1. Kullanıcının v0.2.44 denemesi: seviye, karakter ekranı, uygulama kapatılıp açılınca kayıt
2. Onay gelirse Aşama 6 kapanır; Aşama 7 (envanter ve ganimet) planı sunulur, onaysız başlanmaz
Beklemede: meşaleleri görüntüyü bozmadan hafifletme denemesi (GPU 30,6 / 33 ms), karar kullanıcıda.
Suikastçı ve Kara Şövalye sonradan `classes.gd` içine eklenebilir.

## Aşama 6c'de yapılanlar (v0.2.44)
- Kurallar `scripts/combat/progression.gd`, ağaç `passives.gd`; ekran `scripts/ui/character_panel.gd`, `passive_tree.gd`
- En çok 20. seviye; deneyim yalnız dalga düşmanlarından (12/18/20/60). İlk tam turda (220) 4. seviye
- Seviye başına 3 nitelik, 1 yetenek, 1 pasif puanı; sıfırlama serbest
- Güç: +4 can. Çeviklik: +1,5 dayanıklılık, +%0,4 kritik. Zeka: +%1 element, %0,5 kısa bekleme. Ana nitelik puan başına +%2 hasar
- Yetenek seviyesi 1–5: +%15 hasar, %5 kısa bekleme
- Pasif ağaç: 18 düğüm, üç kol; sınıfın kök düğümü bedava
- Her sınıfın ayrı karakteri, `user://characters.json` (yedekli). Sv 1 puansız karakter eskisiyle aynı oynar
- Açık: denge sınanmadı; yanma hasarı niteliklerle artmıyor; düşmanlar seviyeye göre güçlenmiyor

## Kontrol ve savaş yenilemesi (v0.2.43)
İstek: Path of Exile 2 tarzı mobil kontrol; grafik, harita ve karakterler değişmeden. Bahsedilen referans görseller ulaşmadı, yazılı 9 maddeye göre yapıldı.
- Düzen: `scripts/core/control_layout.gd`; düzenleme ekranı `scripts/ui/control_editor.gd` (menü > "Kontrolleri düzenle"): taşıma, boyut %70–150, yetenek yuvası değiştirme, varsayılan; ayarlara kaydedilir
- Saldır/Ağır/yetenek düğmesinden sürükleyerek nişan (Ağır ve yetenekler parmak kalkınca uygulanır)
- Nişan verilmezse yumuşak hedef kilidi (hedefin altında halka); joystick yönü artık nişanı belirlemez (Şimşek atılışı hariç)
- Saldırırken yürüme: hafif 2,6 m/sn, ağır/yetenek 1,6 m/sn; bacaklar `scripts/game/legs_overlay.gd`
- Kor Girdabı (dönüş) ve Şimşek Atılışı'nda bacak karışımı yok
Açık: telefonda denenmedi (nişan hissi, geri geri yürüme görüntüsü, düğme yerleri); menüdeki düğmeye basma otomatik denetimde yok.

## Aşama 6b'de yapılanlar (v0.2.40)
- Okçu yerine bıçak atan Avcı (kullanıcı seçimi A, 29.12; yay animasyonu yok)
- Sınıf menüdeki "Sınıf" düğmesinden seçilir ve kaydedilir
- Büyücü (80 can): ışık küresi atışı, patlayan ağır küre, büyü kalkanı; Göktaşı, Buz Halkası, Zincir Şimşek
- Avcı (90 can): bıçak atışı, delip geçen ağır bıçak; Yelpaze, Buz Bıçağı, Patlayan Bıçak
- Uzaktan saldırılar görünen rakibe nişan alır (nişan kuralı v0.2.43'te değişti, yukarıya bak); vurulan düşman saldıranı arar
- Mermiler `scripts/game/player_shots.gd`; CI iki sınıfı ayrı ayrı dener (`--smoke-class --class=mage|hunter`)

## Aşama 6b'de açık kalanlar
- Telefonda denenmedi: nişan hissi, denge, GPU maliyeti, takılma bilinmiyor.
- Büyücü ve Avcı ayrı model değil; korucu kıyafetinin renklendirilmiş hâli.
- Avcının hafif ve ağır atışı aynı fırlatma hareketi. Ses yok.

## Aşama 6a'da yapılanlar (v0.2.36)
- Sınıf ve yetenek tanımları: `scripts/combat/classes.gd`, `skills.gd` (sayılar `combat_rules.gd`)
- Savaşçı: Kor Girdabı (çevre, ateş, yanma, 6 sn), Buz Yarığı (ileri, buz, yavaşlatma, 8 sn), Şimşek Atılışı (atılma, şok, 7 sn); her biri 20 dayanıklılık
- Şok alan düşman %30 fazla hasar alır; düşman türlerinin elemente zayıflık/dirençleri var
- Efektler `scripts/game/skill_fx.gd`, durum görüntüsü `status_fx.gd`
- Yeni düğmeler: Kor, Buz, Şimşek (PC: 1/2/3)

## Aşama 6a'da açık kalanlar
- Telefonda denenmedi: his, düğme yerleşimi, efektlerin GPU maliyeti ve ilk kullanımda takılma bilinmiyor.
- Efektler sade: ateş halkasının ortası parlak, şimşek izi iki ince çizgi.
- Yetenek animasyonları mevcut kılıç kliplerinden; ses yok.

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

## Aşama 5'te yapılanlar (v0.2.31)
- Küllenmişler (`scripts/enemy/enemy_types.gd`): Sürüklenen (yavaş, pençe), Yağmacı (baltalı, hızlı, yaralanınca bir kez geri çekilir), Tarikatçı (uzaktan ateş topu, yaklaşınca kaçar), Cellat (büyük, ağır darbesi "!!" bloklanamaz)
- Karar mantığı `brain.gd`: devriye, görme konisi + yakını duyma, tepki süresi, arama, vazgeçme, sıra bekleme; uyarılan yakındakileri uyandırır
- Sütun ve sandık çevresinden dolaşma (`nav_grid.gd`, A*)
- 3 dalga (`scripts/game/encounter.gd`): dalga arası +40 can, yenilince aynı dalga, sonunda "ZAFER" ve baştan
- Aynı anda en çok 2 yakın dövüşçü ve 1 büyücü saldırır
- Ateş topu kaçınılabilir, bloklanabilir; karşı savunmayla geri döner
- Dalga düğmesi "Savaşa gir", eski manken "Antrenman mankeni"
- HUD: düşman can çubukları, dalga sayacı, ekran dışı okları
- "GPU ölç" düğmesi: savaş durur, özellikler tek tek kapatılıp süre ölçülür (yaklaşık 30 sn)
- Oyuncu modeli 12 parçadan 5 yüzeye birleştirildi (görünüm aynı)
- Modeller: `assets/characters/ashen/KAYNAK.md`, balta `assets/weapons/KAYNAK.md` (CC0)

## v0.2.33 (kullanıcı isteği)
- Blok tuşu saldırıyı her an keser; parmağı Saldır'dan Blok'a kaydırmak da olur.
- Joystick saldırıyı vuruştan hemen sonra keser (hafif: 0,40 / 0,48 sn); kombo 0,5 sn hatırlanır. Saldır basılıyken kesmez.
- Darbe sırasında basılan yuvarlanma kaybolmaz; oyuncunun sersemlemesi 0,45 → 0,30 sn.

## Aşama 5'te açık kalanlar
- Zorluk dengesi ve uzun süreli ısınma belirsiz; Windows'ta denenmedi.
- Düşmanlar aynı CC0 kıyafet parçalarının renklendirilmiş hâli; özgün canavar tasarımı değil.
- Yuvarlanarak düşmanların arasından geçme, ateş topundan yuvarlanarak kaçma ve saldırı sırası sınırı sahne denetiminde yok.
- Ses yok. Boss'lar Aşama 8'de, elementel hasar Aşama 6'da.

## Performans notları
- v0.2.31'de çok uzun kare görülmedi (en uzun 58 ms).
- Bellek başta 901 MB (önceki sürümlerden yüksek, nedeni bilinmiyor), 2 dakikada +39 MB.
- GPU 28,5 ms / 33 ms; en büyük kalem meşaleler (kapatınca 29,5 → 21,8). Kalite düşürülmedi.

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
