# Sürüm ve test raporu

Güncel yayın: v0.2.44 (ön sürüm); telefonda henüz denenmedi. A16'da ölçülen son sürüm v0.2.43.

## Yapılan kontroller

| Kontrol | Tarih | Sonuç |
|---|---|---|
| 16 dosyanın okunarak incelenmesi | 27.12.2026 | Yeni hata görülmedi |
| `res://` dosya yolları (17 referans) | 27.12.2026 | Eksik yok |
| Profil ayar anahtarları | 27.12.2026 | Üç profilde de var |
| Derleme dosyası: YAML okuma, 6 komut bloğunda `bash -n` | 27.12.2026 | Geçti |
| İmza anahtarı açılıyor, B64 metni anahtarla aynı | 27.12.2026 | Geçti |
| Sürüm/paket adı komutu (geçici kopyada) | 26.12.2026 | Geçti |

## GitHub Actions, ilk derleme (27.12.2026, Godot 4.8 stable)
https://github.com/aykutcanaykut07-cell/dark-argp/actions/runs/52025369065

| Kontrol | Sonuç |
|---|---|
| İçe aktarma ve GDScript derlemesi | Betik/ayrıştırma hatası yok |
| Otomatik testler | 17 kontrol geçti |
| Duman testi (ekransız: menü → test sahnesi) | Geçti; görüntü çizilmedi, FPS ölçülmedi |
| Windows derlemesi | Dosya oluştu; çalıştırılmadı, yayımlanmadı |
| Android APK | Başarısız: imza gizli değerleri eklenmemiş |

## İkinci derleme: v0.1.2 (27.12.2026)
https://github.com/aykutcanaykut07-cell/dark-argp/releases/tag/v0.1.2

| Kontrol | Sonuç |
|---|---|
| Otomatik testler (17) ve ekransız duman testi | Geçti |
| Android APK derlemesi | Oluştu, 25,9 MB |
| İmza sertifikası | Proje anahtarıyla eşleşiyor (SHA-256 502c7ffd…) |
| APK içeriği | Arşiv sağlam, yalnız arm64, paket adı doğru, test dosyası yok |
| Windows ZIP | Yayımlandı, 37,5 MB, çalıştırılmadı |

## Galaxy A16, v0.1.2 (27.12.2026, kullanıcının ekran görüntüsü)

| Kontrol | Sonuç |
|---|---|
| Kurulum ve açılış | Test sahnesi çalışıyor |
| Test ekranındaki düğmeler ve yazılar | Ekrana sığıyor |
| FPS, Orta profil, 03:14 anında | **Hedefin altında**: ortalama 22,5, en yavaş %1 18,5 (hedef ≥30) |
| Görüntü belleği | 164 MB |
| Bellek (RAM) göstergesi | **Hata**: "ölçülemiyor" |

## v0.1.3 değişiklikleri
- Zeminde üç yönlü doku kaplama kaldırıldı; ay gölgesi iki bölme, 40 m mesafe.
- Android bellek sorgusu değiştirildi; GPU/CPU süresi ve 90 sn teşhis testi eklendi.
- Derleme, 17 test ve ekransız duman testi (teşhis akışı dahil) geçti; APK aynı anahtarla imzalandı.
- FPS ve bellek düzeltmesinin telefonda işe yarayıp yaramadığı **henüz bilinmiyor**.

## Galaxy A16, v0.1.3 (27.12.2026, kullanıcının raporu)
Orta profil, 2340x1080, 3D ölçek 0,75, ekran 90 Hz. GPU 36,7 ms, CPU 2,2 ms: sınır ekran kartı.
Bellek göstergesi çalışıyor (555 MB). 246 çizim çağrısı.

| Kapatılan özellik | FPS | GPU ms |
|---|---|---|
| Yok (temel) | 22,5 | 38,6 |
| Ay gölgesi | 22,5 | 35,6 |
| Meşale gölgeleri | 22,5 | 29,8 |
| Parlama | 22,6 | 35,9 |
| Kıvılcımlar | 22,5 | 38,1 |
| Meşale ışıkları | 30,0 | 17,5 |
| Figürler | 22,5 | 32,8 |
| 3D ölçek 0,60 | 22,5 | 31,9 |
| Yok (tekrar) | 23,9 | 37,6 |

Sonuç: 30 FPS hedefi bu sürümde **tutmadı**. En büyük yük meşale ışıkları.

## v0.1.4
Parçalı zemin (gölge çizimine katılmaz) ve meşale görünüm seçenekleri A–D.
Derleme, 17 test, ekransız duman testi ve APK imzası geçti. Telefonda etkisi **bilinmiyor**.

## Galaxy A16, v0.1.4 karşılaştırması (27.12.2026, kullanıcının raporu)

| Görünüm | FPS | GPU ms |
|---|---|---|
| Şimdiki (parçalı zemin) | 22,5 | 37,2 |
| A: hafif meşale gölgesi | 22,5 | 32,4 |
| B: tek meşale gölgesi | 22,5 | 32,3 |
| C: meşale gölgesi yok | 22,5 | 27,7 |
| D: C + 4 meşale ışığı | 30,0 | 24,6 |

Kullanıcı **C**'yi seçti.

## v0.1.5
- Orta profilde meşale gölgesi kapalı (Yüksek profilde 2 meşale gölgesi sürüyor).
- Android kare zamanlaması `swappy_mode=0`.
- Derleme, 17 test ve ekransız duman testi geçti. Telefonda FPS **henüz ölçülmedi**.

## Galaxy A16, v0.1.5, 10 dakikalık test (27.12.2026, kullanıcının raporu)
Orta profil, 30 FPS sınırı, 2340x1080, 3D ölçek 0,75.

| Ölçü | Sonuç |
|---|---|
| Süre | 614 sn |
| Ortalama FPS | 30,0 (10 dakikanın her biri 30,0) |
| En yavaş %1 | 25,7 FPS |
| GPU / CPU | 26,1 ms / 1,3 ms |
| Bellek / görüntü belleği | 543 MB / 132 MB |

Hedef (10 dakika ≥30 FPS): **tuttu**.

## Aşama 1 kapanışı (27.12.2026, kullanıcı bildirimi)
Güncellemede 30 FPS seçimi korundu; telefon ısınmadı.

## Aşama 2, v0.2.8 (27.12.2026, GitHub Actions)

| Kontrol | Sonuç |
|---|---|
| Birim kontrolleri | 24 geçti |
| Hareket denetimi (ekransız, sanal dokunma): joystick, iki parmakla hızlı koşu, çarpışma, durma, yakınlaştırma | Geçti |
| Ekran görüntüsü (yazılım Vulkan, mobile renderer) | Model, animasyon ve kontroller göründü; FPS değerleri anlamsız |
| APK | Aynı imza, 29,6 MB |

## Galaxy A16, v0.2.8 hareket testi (27.12.2026, kullanıcı)

| Ölçü | Sonuç |
|---|---|
| Kontroller | Rahat |
| Ayak kayması | Görülmedi |
| Koşu hızı | Fazla hızlı; biraz azaltılması istendi |
| Süre | 367 sn |
| Ortalama FPS / en yavaş %1 | 29,9 / 19,7 |
| GPU / çizim çağrısı / bellek | 20,3 ms / 69 / 553 MB |

## v0.2.9
Koşu 3,8→3,4 m/sn, hızlı koşu 6,2→5,4 m/sn. Derleme, 24 kontrol ve hareket denetimi geçti.

## v0.2.10
İki hareket stili. Derleme, 29 birim kontrolü, iki stili de dolaşan hareket denetimi ve APK imzası geçti.
Telefonda **henüz denenmedi**.

## v0.2.11
Kullanıcı v0.2.10'daki "Koş + Depar" stilini seçti; kalıcı yapıldı, diğer stil kaldırıldı.
Derleme, 24 birim kontrolü, hareket denetimi ve APK imzası geçti.

## Aşama 3, v0.2.12–v0.2.15 (27.12.2026, GitHub Actions)

| Kontrol | Sonuç |
|---|---|
| Birim kontrolleri | 24 geçti |
| Ekransız duman testi ve dokunmayla hareket denetimi | Geçti |
| Ekran görüntüsü (yazılım Vulkan, mobile renderer) | Kaplamalar, alev, eşyalar göründü; FPS değerleri anlamsız |
| APK / Windows ZIP (v0.2.15) | Oluştu; APK 44,7 MB (önceki 29,6 MB) |

Görüntülerden düzeltilenler: duvar dipleri karanlıktı, sarmaşık rengi yanlıştı, sandıklar sancağın önündeydi.

## Galaxy A16, v0.2.15 hareket testi (27.12.2026, kullanıcının raporu)
Orta profil, 30 FPS sınırı, 2340x1080, 3D ölçek 0,75.

| Ölçü | Sonuç | v0.2.8 |
|---|---|---|
| Süre | 294 sn | 367 sn |
| Ortalama FPS / en yavaş %1 | 29,9 / 19,7 | 29,9 / 19,7 |
| GPU | 24,8 ms | 20,3 ms |
| Çizim çağrısı | 122 | 69 |
| Bellek | 553 MB | 553 MB |

Ortalama hedefte. En yavaş %1 yeni grafiklerden önceki değerle aynı; nedeni henüz bilinmiyor.
Görünüm ve ısınma için kullanıcı yorumu bekleniyor.

## v0.2.17
Rapora takılma teşhisi (kare süresi dağılımı) eklendi. 25 birim kontrolü ve hareket denetimi geçti.

## Galaxy A16, v0.2.17, Düşük profil (27.12.2026, kullanıcının raporu)
30 FPS sınırı, 2340x1080, 3D ölçek 0,60.

| Ölçü | Sonuç |
|---|---|
| Süre / kare | 250 sn / 7513 |
| Ortalama FPS / en yavaş %1 | 30,0 / 28,5 |
| 40 ms üstü kare / en uzun kare | 0 / 38 ms |
| GPU / çizim çağrısı / bellek | 11,0 ms / 48 / 460 MB |

Takılma yok, ısınma yok. Kullanıcı yeni görünümü "iyi idare eder" buldu.
Orta profilin kare dağılımı henüz ölçülmedi.

## v0.2.18–v0.2.19 (27.12.2026): korucu karakteri
| Kontrol | Sonuç |
|---|---|
| Birim kontrolleri ve dokunmayla hareket denetimi | 25 kontrol ve denetim geçti |
| Ekran görüntüsü | Kıyafet göründü; göğüsteki ten rengi taşma görülüp giderildi |
| Koşu klipleri | Süreleri eski kliplerle aynı (en fazla 1 kare fark) |
| APK | 42,9 MB; CI ekran görüntüleri ve eski manken pakette yok |

Telefonda **henüz denenmedi**: karakter görünümü, ayak kayması, FPS.

## Galaxy A16, v0.2.19, Düşük profil (27.12.2026, kullanıcının raporu)
30 FPS sınırı, 2340x1080, 3D ölçek 0,60.

| Ölçü | Sonuç |
|---|---|
| Süre / kare | 245 sn / 7354 |
| Ortalama FPS / en yavaş %1 | 30,0 / 27,6 |
| 40 ms üstü kare | 4 (hepsi ilk 30 sn'de); en uzun 43 ms |
| GPU / çizim çağrısı / bellek | 13,4 ms / 56 / 453 MB |

Kullanıcı: görünüm "idare eder", ayak kayması yok, ısınma ve takılma yok.
Yeni karakterle Orta profil ölçülmedi.

## Galaxy A16, v0.2.19, Orta profil (28.12.2026, kullanıcının raporu)
30 FPS sınırı, 2340x1080, 3D ölçek 0,75.

| Ölçü | Sonuç |
|---|---|
| Süre / kare | 140 sn / 4202 (istenen 5 dakikadan kısa) |
| Ortalama FPS / en yavaş %1 | 30,0 / 28,3 |
| 40 ms üstü kare / en uzun kare | 0 / 39 ms |
| GPU / çizim çağrısı / bellek | 25,3 ms / 186 / 591 MB |

Takılma bu oturumda görülmedi. v0.2.8 ve v0.2.15'teki en yavaş %1 = 19,7 değerinin
nedeni belirlenemedi. Bu sürümde uzun süreli ısınma Orta profilde ölçülmedi.

## Aşama 4, v0.2.24 (28.12.2026, GitHub Actions)

| Kontrol | Sonuç |
|---|---|
| Birim kontrolleri | 56 geçti |
| Sahne denetimi (dokunma olayları) | Hafif saldırı, 3'lü kombo, ağır saldırı, yuvarlanma (4,37 m), blok, karşı savunma, karşı saldırı kritiği, yenilme/yeniden doğuş, hedefin yıkılıp kalkması geçti |
| Ekran görüntüsü (yazılım çizici; FPS anlamsız) | Kılıç, iz, hasar yazısı, uyarı, düğmeler görüldü |
| APK | 45,2 MB; CI ekran görüntüleri pakette yok |

Geliştirme sırasında bulunup giderilenler: yanlış yazılmış bir dayanıklılık testi; hedefin
bekleme animasyonu adı yüzünden betik hatası; turuncu görünen kılıç; kare kıvılcımlar;
can çubuğuyla çakışan yazı; kopuk savuruş izi.

Telefonda ve Windows'ta **denenmedi**.

## Galaxy A16, v0.2.24, Orta profil, savaş (28.12.2026, kullanıcının raporu)
30 FPS sınırı, 2340x1080, 3D ölçek 0,75. 133 vuruş yapıldı, 18 vuruş yendi.

| Ölçü | Sonuç | v0.2.19 (savaşsız) |
|---|---|---|
| Süre / kare | 291 sn / 8698 | 140 sn / 4202 |
| Ortalama FPS / en yavaş %1 | 29,9 / **18,8** | 30,0 / 28,3 |
| 40 / 50 / 70 ms üstü kare | 150 / 37 / 2 (40 ms üstünün 23'ü ilk 30 sn'de) | 0 / 0 / 0 |
| En uzun kare | 214 ms | 39 ms |
| GPU (anlık) / çizim çağrısı / bellek | 30,8 ms / 207 / 645 MB | 25,3 ms / 186 / 591 MB |

**Takılma var.** Tahmin (kanıtlanmadı): her vuruşta yeni malzeme ve düğüm üretiliyor,
kıvılcım gölgelendiricisi serbest kalıp yeniden derleniyordu.

v0.2.26 önlemi: efektler açılışta bir kez kurulup ısıtılıyor ve yeniden kullanılıyor.
Rapora darbe anındaki takılma sayısı ve ortalama GPU süresi eklendi. **Telefonda doğrulanmadı.**

## Galaxy A16, v0.2.26, Orta profil, savaş (28.12.2026, kullanıcının raporu)
54 vuruş yapıldı, 10 vuruş yendi.

| Ölçü | v0.2.24 (291 sn) | v0.2.26 (141 sn) |
|---|---|---|
| Ortalama FPS / en yavaş %1 | 29,9 / 18,8 | 29,9 / 19,7 |
| 40 ms üstü kare | 150 (dakikada 31) | 17 (dakikada 7); 5'i darbe anında |
| 70 ms üstü kare / en uzun | 2 / 214 ms | 4 / 206 ms |
| GPU / çizim çağrısı / bellek | 30,8 ms (anlık) / 207 / 645 MB | 29,8 ms (ortalama, en yüksek 85,2) / 206 / 880 MB |

Sık takılma büyük ölçüde giderildi. Açık: birkaç çok uzun kare (neden bilinmiyor), GPU
süresi 33 ms sınırına yakın, bellek artışının nedeni bilinmiyor.

v0.2.27: uzun karelerin anı, başlangıç/güncel bellek, görüntü belleği ve nesne sayısı rapora
eklendi. Telefonda denenmedi.

## Aşama 5, v0.2.31 (28.12.2026, GitHub Actions)

| Kontrol | Sonuç |
|---|---|
| Birim kontrolleri | 84 geçti (düşman kararları, yol bulma, dalga doğuş yerleri dahil) |
| Antrenman denetimi (dokunma olayları) | Geçti |
| Savaş denetimi (ekransız) | Fark etme, yaklaşıp vurma, tek savuruşla iki düşman, ölüm, sütun çevresinden dolaşma, can yenilenmesi, 3 dalga, ateş topu ve karşı savunmayla geri dönmesi, bloklanamayan darbe, yenilince dalganın tazelenmesi, zafer ve baştan başlama, GPU ölçümünün çalışıp rapora yazılması geçti |
| Ekran görüntüsü (yazılım çizici; FPS anlamsız) | Dört düşman türü ayırt ediliyor; üst üste binen düğme, gizlenen oklar ve ekran dışı kalan uyarı görülüp düzeltildi |
| APK | 48,7 MB, arşiv sağlam, yalnız arm64, ekran görüntüleri pakette yok |

Ekransız ortamda ekran kartı süresi 0 okunur: GPU ölçümünün yalnız akışı denendi, değerleri denenmedi.

## Galaxy A16, v0.2.31, Orta profil, dalga savaşı (28.12.2026, kullanıcının raporu)
30 FPS sınırı, 2340x1080, 3D ölçek 0,75. 3. dalgaya ulaşıldı; 61 vuruş, 10 öldürme, 12 vuruş yendi.

| Ölçü | Sonuç |
|---|---|
| Süre / kare | 124 sn / 3715 |
| Ortalama FPS / en yavaş %1 | 30,0 / 25,8 |
| 40 / 50 / 70 ms üstü kare, en uzun | 9 / 1 / 0, 58 ms |
| GPU ortalama (en yüksek) / çizim çağrısı | 28,5 ms (38,9) / 229 |
| Bellek başta / sonda / görüntü belleği | 901 / 940 MB / 244 MB |

Ekran kartı dökümü (ms): taban 29,5; ay gölgesi kapalı 26,2; parlama kapalı 26,9;
meşaleler kapalı 21,8; karakter ışıkları kapalı 26,7; karakterler gizli 25,4; korlar kapalı 27,9;
3D ölçek 0,65 25,4. En büyük tek kalem meşale ışıkları. Ayar değiştirilmedi.

Kullanıcı: vur-kaç çok zor; saldırırken hemen blok yapabilmek istiyor.

## v0.2.33 (28.12.2026, GitHub Actions): tepki değişiklikleri
| Kontrol | Sonuç |
|---|---|
| Birim kontrolleri | 92 geçti |
| Sahne denetimi | Saldırırken blok (düğme ve kaydırma), vuruştan sonra joystick ile kaçış, savaş denetimi geçti |

Telefonda **denenmedi**: hissin düzelip düzelmediği bilinmiyor.

## Aşama 6a, v0.2.36 (29.12.2026, GitHub Actions): Savaşçı yetenekleri
| Kontrol | Sonuç |
|---|---|
| Birim kontrolleri | 105 geçti |
| Oyun ve savaş denetimi (ekransız) | Geçti; şimşek atılışı 4,60 m ilerledi |
| Ekran görüntüsü (yazılım çizici; FPS anlamsız) | Ateş, yanma, buz, şimşek görüldü; fazla parlak ateş ve kalın şimşek izi kısıldı |
| APK | 48,8 MB, arşiv sağlam, yalnız arm64, ekran görüntüleri pakette yok, imza beklenen sertifika |

Telefonda **denenmedi**.

## Aşama 6b, v0.2.40 (01.01.2027, GitHub Actions): Büyücü ve Avcı
| Kontrol | Sonuç |
|---|---|
| Birim kontrolleri | 122 geçti |
| Oyun ve Savaşçı savaş denetimi | Geçti |
| Büyücü ve Avcı sahne denetimi (dokunma olaylarıyla) | Geçti: uzaktan vuruş, üç yetenek, durum etkileri, joystick nişanı, blok, karşı saldırı |
| Ekran görüntüsü (yazılım çizici; FPS anlamsız) | Görüldü; Buz Halkası kısıldı, uçan bıçak belirginleştirildi |
| APK | 49,1 MB, arşiv sağlam, yalnız arm64, ekran görüntüleri pakette yok |

Telefonda **denenmedi**.

## Yapılmayan kontroller

| Kontrol | Neden |
|---|---|
| A16: v0.2.33 vur-kaç ve blok hissi | Telefonda henüz denenmedi |
| A16: v0.2.40 üç sınıf, efektlerin GPU süresi ve takılma | Telefonda henüz denenmedi |
| A16: dalga savaşında 5 dakikadan uzun ısınma | Denenmedi |
| A16: yeni görünümde uzun süreli ısınma | 5 dakikadan uzun denenmedi |
| A16: Yüksek profil | Ölçülmedi |
| Windows: çalıştırma, klavye ve fare | Bilgisayarda denenmedi |

## v0.2.43: kontrol ve savaş yenilemesi (2.1.2027)
| Kontrol | Sonuç |
|---|---|
| Birim testleri | 167 geçti (düzen taşıma/boyut/sınır, bozuk kayıt ayıklama, varsayılan düğmeler çakışmıyor) |
| Oyun, dalga, büyücü ve avcı denetimleri (ekransız, dokunma olaylarıyla) | Geçti |
| Saldırırken yürüme | 2,6 m/sn, bacak karışımı 1,00, yüz hedefte |
| Sürükleyerek nişan | Atış sürüklenen yöndeki rakibe gitti |
| Düzenleme ekranı | Taşıma, boyut, yuva değiştirme, diske yazma geçti |
| Ekran görüntüleri (sanal ekran) | Düzen ve nişan oku görüldü; FPS anlamsız |
| APK | İndirme özeti ve ZIP bütünlüğü doğru, yalnız arm64 |
| Telefon ve Windows | TEST EDİLMEDİ |

İlk derleme (v0.2.41) tip hatasıyla başarısız oldu, düzeltildi.

## Galaxy A16, v0.2.43 (2.1.2027, kullanıcının raporu)
Sınıf Avcı, Orta, 30 FPS sınırı, 68 sn, 3 dalga bitti (12 öldürme, 5 darbe, 12 yetenek; blok ve kaçınma kullanılmadı).

| Ölçüm | Değer | v0.2.31 (124 sn, sınıflar yokken) |
|---|---|---|
| Ortalama FPS | 29,8 | 30,0 |
| En yavaş %1 | 22,0 | 25,8 |
| GPU ortalama | 30,6 ms (en yüksek 46,1) | 28,5 ms |
| >40 ms kare | 35 / 2020 (en uzun 47 ms) | |
| Bellek | 942 → 960 MB | |

Ekran kartı dökümü (ms): taban 30,0 | ay gölgesi kapalı 26,1 | parlama kapalı 26,9 | meşaleler kapalı 21,9 | karakter ışıkları kapalı 26,9 | karakterler gizli 25,9 | korlar kapalı 30,0 | 3D ölçek 0,65 25,5

Sınıf ve süre farklı olduğu için düşüşün nedeni bu iki rapordan ayrılamaz. Kalite değiştirilmedi.
Kullanıcı sonrasında "Sorun yok sıradakine geç" dedi.

## v0.2.44: Aşama 6c (2.1.2027)
| Kontrol | Sonuç |
|---|---|
| Birim testleri | 208 geçti (seviye, puan, ağaç bağlantıları, bozuk kayıt, hasar çarpanı) |
| Dalga denetimi | Öldürme deneyim verdi, seviye atladı, panelde dağıtılan puan savaşa yansıdı (can 112, hasar x1,14), diske yazıldı |
| Oyun, büyücü, avcı denetimleri | Geçti |
| Ekran görüntüleri | Nitelik, yetenek ve ağaç sayfaları görüldü |
| APK | İndirme özeti ve ZIP bütünlüğü doğru, yalnız arm64 |
| Telefon ve Windows | TEST EDİLMEDİ; uygulama kapatılıp açılınca kayıt telefonda doğrulanmalı |
