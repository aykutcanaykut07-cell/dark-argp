# Kurulum ve güncelleme (telefondan)

Bu adımlar henüz uçtan uca denenmedi. Menü adları telefona göre biraz farklı olabilir.

## 1. Depo (hazır)
https://github.com/aykutcanaykut07-cell/dark-argp
Depo herkese açık: kodları ve yayımlanan APK'yı herkes görebilir.

## 2. İki gizli değer
Sayfa: https://github.com/aykutcanaykut07-cell/dark-argp/settings/secrets/actions/new
(Depoda: Settings → Secrets and variables → Actions → New repository secret.)
(GitHub uygulamasında görünmezse tarayıcıdan aç.)

| Ad | Değer |
|---|---|
| `ANDROID_KEYSTORE_B64` | `ANDROID_KEYSTORE_B64.txt` dosyasının tamamı |
| `ANDROID_KEYSTORE_PASSWORD` | `ANDROID_KEYSTORE_PASSWORD.txt` içeriği |

Bu iki dosyayı kendine yedekle, kimseyle paylaşma, **depoya yükleme**.
Kaybolursa yeni sürüm eskisinin üstüne kurulamaz.

## 3. Derleme
- Depoya kod gönderilince Actions sekmesindeki "Derle" işi kendiliğinden başlar.
- Gizli değerler eklenmeden çalışırsa APK adımında hata verir. Ekledikten sonra "Re-run jobs" de.

## 4. APK kurulumu
1. Deponun Releases bölümünden `dark-arpg.apk` dosyasını indir.
2. Dosyayı aç, istenirse tarayıcıya "bilinmeyen uygulama yükleme" izni ver.
3. Samsung Otomatik Engelleyici kurulumu durdurursa (Ayarlar → Güvenlik ve gizlilik)
   geçici olarak kapat, kurulumdan sonra tekrar aç.

## 5. Güncelleme
Yeni APK'yı eskisinin **üstüne** kur. Uygulamayı kaldırma; kaldırırsan kayıtlar silinir.

## 6. Telefonda test
1. Oyun açılıyor mu, menü ekrana sığıyor mu?
2. "Grafik" ve "Kare sınırı" düğmelerine dokun, oyunu kapatıp aç: seçim korunuyor mu?
3. "Grafik: Orta" ile testi başlat, "10 dakika tamam" yazısını bekle.
4. "Raporu kopyala" de ve sohbete yapıştır. Isınmayı da yaz.
5. Geri tuşu menüye dönüyor mu?

## Windows
Releases bölümünden `dark-arpg-windows.zip` indir, klasöre çıkar, `dark-arpg.exe` dosyasını çalıştır.
Henüz hiçbir bilgisayarda denenmedi.
