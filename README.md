# rclone ile Google Drive'a büyük klasör yükleme rehberi (Windows)

Bilgisayarındaki büyük bir klasörü (onlarca, yüzlerce GB) **rclone** ve **kendi Google OAuth istemcin** ile Google Drive'a nasıl yükleyeceğini adım adım anlatan Türkçe bir rehber.

Bu depo aynı zamanda rehberin sahibinin kendi rclone istemcisi için gereken **ana sayfa** ve **gizlilik politikası** sayfalarını GitHub Pages üzerinden yayınlar.

- Rehber (web): https://atiince.github.io
- Gizlilik politikası: https://atiince.github.io/privacy.html

> Bu rehber rclone projesinin resmi belgesi değildir. Google Cloud konsolunun menü adları zaman zaman değişir; bir adım tutmazsa [rclone'un Drive belgesine](https://rclone.org/drive/#making-your-own-client-id) bak.

---

## Neden kendi istemcin?

rclone'un herkesin ortak kullandığı yerleşik Google istemcisi çok yoğun kullanılır. Bu yüzden büyük yüklemelerde sık sık şu hatayı alırsın:

```
Error 403: Rate Limit Exceeded, rateLimitExceeded
```

Ayrıca Google bu ortak istemcinin kullanımını ücretlendireceğini duyurduğu için rclone ekibi ortak istemciyi kaldırmayı planlıyor. Kendi istemcini oluşturmak ücretsizdir, yaklaşık 10 dakika sürer ve kotayı yalnızca sen kullanırsın.

## İçindekiler

1. [rclone'u kur](#1-rcloneu-kur)
2. [Google Cloud'da kendi OAuth istemcini oluştur](#2-google-cloudda-kendi-oauth-istemcini-oluştur)
3. [Uygulamayı yayınla (isteğe bağlı ama önerilir)](#3-uygulamayı-yayınla-isteğe-bağlı-ama-önerilir)
4. [rclone'da Drive bağlantısını kur](#4-rcloneda-drive-bağlantısını-kur)
5. [Klasörü yükle](#5-klasörü-yükle)
6. [Yüklemeyi doğrula](#6-yüklemeyi-doğrula)
7. [Sorun giderme](#7-sorun-giderme)
8. [Yardımcı PowerShell betiği](#8-yardımcı-powershell-betiği)

---

## 1. rclone'u kur

PowerShell'i aç ve şunu çalıştır:

```powershell
winget install Rclone.Rclone
```

Kurulum bitince PowerShell'i kapatıp yeniden aç, sonra kontrol et:

```powershell
rclone version
```

`winget` yoksa https://rclone.org/downloads/ adresinden Windows zip dosyasını indirip içindeki `rclone.exe`'yi bir klasöre (ör. `C:\rclone`) çıkarabilirsin.

## 2. Google Cloud'da kendi OAuth istemcini oluştur

Bunu telefondan ya da herhangi bir bilgisayardan yapabilirsin.

1. https://console.cloud.google.com adresine Google hesabınla gir.
2. Üstteki proje seçiciden **Yeni proje** oluştur (adı örneğin `rclone`).
3. **APIs & Services** bölümünde **Enable APIs and Services**'e bas, `Google Drive API`'yi arat ve **Enable** de.
4. Soldan **Credentials**'a gir. (**Create credentials** sihirbazına değil.)
5. **Configure consent screen**, ardından **Get started**'a bas:
   - **App name:** `rclone`
   - **User support email:** kendi e-posta adresin
   - **Audience:** **External**
   - **Contact information:** kendi e-posta adresin
   - Şartları kabul et ve **Create**'e bas.
6. **Data Access** sayfasında **Add or remove scopes** ile şu kapsamları ekle ve kaydet:
   - `https://www.googleapis.com/auth/drive`
   - `https://www.googleapis.com/auth/docs`
   - `https://www.googleapis.com/auth/drive.metadata.readonly` (isteğe bağlı)
7. **Audience** sayfasında **Add users** ile kendi Gmail adresini **test kullanıcısı** olarak ekle.
8. **Overview** (veya **Clients**) sayfasında **Create OAuth client**'a bas, tür olarak **Desktop app** seç ve **Create** de.
9. Ekranda bir **Client ID** ve bir **Client secret** çıkar. Bunları bir kenara not et.

> **Client ID ve secret'ı kimseyle paylaşma**, bir depoya, ekran görüntüsüne ya da sohbete koyma.

## 3. Uygulamayı yayınla (isteğe bağlı ama önerilir)

Uygulama **Testing** durumundayken verdiğin izin **7 gün sonra** kendiliğinden sona erer ve rclone tekrar oturum açmanı ister. Tek seferlik bir yükleme 7 günden kısa sürecekse bu adımı atlayabilirsin.

Kalıcı olması için uygulamayı **In production** durumuna almak gerekir. Google bunun için bir ana sayfa, bir gizlilik politikası adresi ve yetkili bir alan adı ister. Ücretsiz yol GitHub Pages:

1. GitHub'da `kullaniciadin.github.io` adlı **herkese açık** bir depo oluştur.
2. İçine bir `index.html` (ana sayfa) ve bir `privacy.html` (gizlilik politikası) koy. Bu deponun dosyalarını örnek alabilirsin.
3. Birkaç dakika içinde site `https://kullaniciadin.github.io` adresinde açılır.
4. Google Cloud'da **Branding** sayfasında şunları doldur ve kaydet:
   - **Application home page:** `https://kullaniciadin.github.io`
   - **Application privacy policy link:** `https://kullaniciadin.github.io/privacy.html`
   - **Authorized domains:** `kullaniciadin.github.io`
5. **Audience** sayfasında **Publish app**'e bas ve onayla.

Notlar:

- Yayınlanan ama Google tarafından doğrulanmamış uygulamada oturum açarken "Google bu uygulamayı doğrulamadı" uyarısı çıkar. Kişisel kullanımda bu normaldir (bkz. [Sorun giderme](#7-sorun-giderme)).
- Doğrulanmamış uygulamalar 100 kullanıcıyla sınırlıdır; kişisel kullanım için sorun değildir.
- Başkasının alan adını yazma. Yetkili alan adı senin kontrolündeki bir adres olmalı.
- Google 6 ay boyunca kullanılmayan OAuth istemcilerini silebilir.

## 4. rclone'da Drive bağlantısını kur

PowerShell'de:

```powershell
rclone config
```

Sırasıyla:

| Soru | Cevap |
|---|---|
| `n) New remote` | `n` |
| `name>` | `gdrive` (istediğin bir ad) |
| `Storage>` | `drive` |
| `client_id>` | 2. adımdaki Client ID |
| `client_secret>` | 2. adımdaki Client secret |
| `scope>` | `1` (drive, tam erişim) |
| `service_account_file>` | boş bırak, Enter |
| `Edit advanced config?` | `n` |
| `Use web browser to automatically authenticate?` | `y` |

Tarayıcı açılır; Google hesabınla gir ve izin ver. Ardından:

| Soru | Cevap |
|---|---|
| `Configure this as a Shared Drive (Team Drive)?` | `n` |
| `Keep this "gdrive" remote?` | `y` |

Çalıştığını kontrol et:

```powershell
rclone lsd gdrive:
```

Drive'ındaki klasörler listelenmeli.

**Zaten bir `gdrive` bağlantın varsa** ve ortak istemciden kendi istemcine geçmek istiyorsan, `rclone config` içinde bağlantıyı düzenleyip (`e`) client ID ve secret'ı gir, sonra şunu çalıştır:

```powershell
rclone config reconnect gdrive:
```

## 5. Klasörü yükle

Aşağıdaki örneklerde:

- `D:\KaynakKlasor` yüklemek istediğin yerel klasör,
- `gdrive:Yedek/KaynakKlasor` Drive'daki hedef klasör.

Önce **deneme çalıştırması** yap; hiçbir şey yüklemez, ne yapılacağını gösterir:

```powershell
rclone copy "D:\KaynakKlasor" "gdrive:Yedek/KaynakKlasor" --dry-run --exclude "desktop.ini" --exclude "Thumbs.db" --exclude "*.lnk"
```

Sonra asıl yüklemeyi başlat:

```powershell
rclone copy "D:\KaynakKlasor" "gdrive:Yedek/KaynakKlasor" `
  --exclude "desktop.ini" --exclude "Thumbs.db" --exclude "*.lnk" `
  --transfers 4 --checkers 8 --tpslimit 10 `
  --drive-chunk-size 64M --drive-stop-on-upload-limit `
  --progress `
  --log-file "$env:USERPROFILE\rclone-yukleme.log" --log-level INFO
```

Seçeneklerin anlamı:

- **`copy`**: Yalnızca eksik ya da değişmiş dosyaları kopyalar, Drive'daki hiçbir şeyi silmez. **`sync` kullanma**; `sync` hedefi kaynağa eşitler ve kaynakta olmayan dosyaları Drive'dan siler.
- **`--exclude`**: Windows'un kendi oluşturduğu `desktop.ini`, `Thumbs.db` ve kısayol (`.lnk`) dosyalarını atlar.
- **`--transfers 4`**: Aynı anda 4 dosya yükler. Bağlantın hızlıysa 8'e çıkarabilirsin.
- **`--tpslimit 10`**: Saniyedeki istek sayısını sınırlar; 403 hız sınırı hatalarını azaltır.
- **`--drive-chunk-size 64M`**: Büyük dosyalarda yüklemeyi hızlandırır (dosya başına daha fazla RAM kullanır).
- **`--drive-stop-on-upload-limit`**: Google'ın günlük 750 GB yükleme sınırına gelince boşuna denemek yerine durur.
- **`--log-file`**: Her şeyi kullanıcı klasöründeki `rclone-yukleme.log` dosyasına yazar.

Yükleme yarıda kalırsa **aynı komutu tekrar çalıştır**. rclone zaten yüklenmiş dosyaları atlar ve kaldığı yerden devam eder.

### Arka planda çalıştırmak

PowerShell penceresini kapatsan da devam etmesi için:

```powershell
Start-Process -WindowStyle Hidden -FilePath "rclone" -ArgumentList @(
  'copy', 'D:\KaynakKlasor', 'gdrive:Yedek/KaynakKlasor',
  '--exclude', 'desktop.ini', '--exclude', 'Thumbs.db', '--exclude', '*.lnk',
  '--transfers', '4', '--checkers', '8', '--tpslimit', '10',
  '--drive-chunk-size', '64M', '--drive-stop-on-upload-limit',
  '--stats', '1m', '--stats-one-line',
  '--log-file', "$env:USERPROFILE\rclone-yukleme.log", '--log-level', 'INFO'
)
```

İlerlemeyi izlemek için:

```powershell
Get-Content "$env:USERPROFILE\rclone-yukleme.log" -Tail 20 -Wait
```

Durdurmak için:

```powershell
Stop-Process -Name rclone
```

> Bilgisayar uyku moduna geçerse yükleme durur. Uzun yüklemelerde güç ayarlarından uykuyu geçici olarak kapat.

## 6. Yüklemeyi doğrula

Yükleme bitince yerel klasörle Drive'ı karşılaştır:

```powershell
rclone check "D:\KaynakKlasor" "gdrive:Yedek/KaynakKlasor" --one-way `
  --exclude "desktop.ini" --exclude "Thumbs.db" --exclude "*.lnk"
```

- **`--one-way`**: Yalnızca yereldeki dosyaların Drive'da olup olmadığına bakar.
- Sonunda `0 differences found` görüyorsan her dosya eksiksiz ve aynı (MD5 karşılaştırmasıyla) yüklenmiştir.

Boyut ve dosya sayısını karşılaştırmak için:

```powershell
rclone size "D:\KaynakKlasor"
rclone size "gdrive:Yedek/KaynakKlasor"
```

## 7. Sorun giderme

### `Error 403: Rate Limit Exceeded` / `rateLimitExceeded`

- Ortak rclone istemcisini kullanıyorsundur. [2. adım](#2-google-cloudda-kendi-oauth-istemcini-oluştur) ile kendi istemcini oluştur ve bağlantıya gir.
- Kendi istemcinle de alıyorsan `--tpslimit` değerini düşür (ör. `5`) ve `--transfers`'ı azalt.
- Bağlantının gerçekten kendi istemcini kullandığını görmek için `rclone config show gdrive:` çıktısında `client_id` satırı dolu olmalı.

### `User rate limit exceeded` / `uploadLimitExceeded`

Google bir hesaba günde en fazla **750 GB** yüklemeye izin verir. Sınır yaklaşık 24 saat sonra sıfırlanır. Ertesi gün aynı komutu çalıştır; rclone kaldığı yerden devam eder.

### "Google bu uygulamayı doğrulamadı" ekranı

Kendi oluşturduğun, doğrulanmamış uygulamada bu uyarı normaldir. **Gelişmiş** (Advanced) bağlantısına, ardından **rclone adlı uygulamaya git (güvenli değil)** seçeneğine bas. Bunu yalnızca **kendi oluşturduğun** uygulama için yap.

### `Error 403: access_denied`

Uygulama **Testing** durumunda ve oturum açtığın hesap test kullanıcısı değil. Google Cloud'da **Audience** sayfasından hesabını test kullanıcısı olarak ekle.

### Bir hafta sonra `invalid_grant` / `token expired`

Uygulama **Testing** durumundaysa izin 7 günde biter. İki seçenek:

- Uygulamayı yayınla ([3. adım](#3-uygulamayı-yayınla-isteğe-bağlı-ama-önerilir)).
- Ya da izni yenile:

  ```powershell
  rclone config reconnect gdrive:
  ```

### **Publish app** düğmesi gri

**Branding** sayfasında uygulama adı, destek e-postası, ana sayfa ve gizlilik politikası adresleri eksik. Bunları ve yetkili alan adını doldur, kaydet, sonra **Audience** sayfasına dön.

### Yetkili alan adı kabul edilmiyor

`github.com` gibi sana ait olmayan bir alan adı yazma. GitHub Pages kullanıyorsan `kullaniciadin.github.io` yaz ve ana sayfa ile gizlilik adreslerinin de bu alan adı altında olduğundan emin ol.

## 8. Yardımcı PowerShell betiği

[`scripts/drive-yukle.ps1`](scripts/drive-yukle.ps1) 5. ve 6. adımları tek komutta yapar: önce isteğe bağlı deneme çalıştırması, sonra yükleme, en sonda doğrulama.

```powershell
# Betiği indirdikten sonra (bir kez):
Unblock-File .\scripts\drive-yukle.ps1

# Deneme çalıştırması:
.\scripts\drive-yukle.ps1 -Kaynak "D:\KaynakKlasor" -Hedef "gdrive:Yedek/KaynakKlasor" -Deneme

# Asıl yükleme ve doğrulama:
.\scripts\drive-yukle.ps1 -Kaynak "D:\KaynakKlasor" -Hedef "gdrive:Yedek/KaynakKlasor"
```

PowerShell betik çalıştırmaya izin vermiyorsa, yalnızca o pencere için:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
```

---

## Güvenlik

- `rclone.conf` dosyası Drive erişim anahtarını içerir. Kimseyle paylaşma, depoya koyma. Yerini görmek için: `rclone config file`.
- İstersen `rclone config` içinde **s) Set configuration password** ile yapılandırmayı şifreleyebilirsin.
- Client ID ve secret'ını yanlışlıkla paylaştıysan Google Cloud'da **Clients** sayfasından istemciyi sil ve yenisini oluştur.

## Kaynaklar

- rclone Google Drive belgesi: https://rclone.org/drive/
- rclone komut belgeleri: https://rclone.org/commands/
- Google Drive depolama ve yükleme sınırları: https://support.google.com/a/answer/172541

## Lisans

[MIT](LICENSE)
