# REHBER — Tek Komutla İmaj Kurma ve Flash

<!-- STATUS-2026-12-21-START -->
> **Güncel Proje Durumu (2026-12-21 — Aktif dal: `tulip-16k-mixed`)**
> - **Çalışanlar (Canlı Doğrulandı):** iOS 16.7.16 (`20H392`, D22AP) 16K Gold + 4K Silver (`TOPAZ_MIXED`); XTRM CPU OC Gold **2.457 GHz** (`2008`, `L=128`) + Silver **2.016 GHz** (`2009`, `L=96/105`); Adreno 509 GPU + A509 ECO fix (`c440c7f`, `430 MHz`, `2dba212` `LVMetal`/Mesa); **Arka (`S5K2L7`) + Ön (`S5K3T1`) Kamera video & fotoğraf çekim/kayıt** (`LVMC0003` boş cache ile beyaz-negatif çözüldü); WCN3990 Wi-Fi; TAS2557 Ses (`audio_ios=1`); Ekran 60Hz + Backlight; Safari; Haptics; Temiz journaled HFS+ (`2007`, `22747 MiB`); Saat UTC+3 `Europe/Istanbul` (`2010` v2).
> - **Derleme / Test Aşamasında:** Temiz `1544`–`1562` (`1545-mixslots` unnest donması yüzünden çıkarıldı, `1551` `mediaserverd` RAM limiti dahil, CI `50786459519` yeşil); `2011-tulip-defaults` (36 altın ayar kernel varsayılanı, `CMDLINE` 552 B → 124 B); `2012-tulip-shot12-vfe1` (gerçek 12 MP `4032x3024` + `0xB0000000` tampon + VFE1 ön/arka GRBG `0x9c`/`0xca`).
> - **Çalışmayan / Eksik / Bilinen Sınırlar:** Bluetooth (`bt=0`, sıradaki hedef `BT-PLAN.md` / `reason=1201`); Kamera NRF/HDR (`LVMetal.cache` yeni `2dba212` `spv2ir3` ile yeniden derlenecek); VFE1 donanım still (`lv_vfe_still=1`, `2012` ile canlı test bekliyor); Portre modu (`1549`–`1560`, öncelik dışı); On-device IPA yükleyici (`/Applications/`, planlandı); ABL 35 MB boot sınırı (`ul-part1` `libOSMesa` 35M + `ul-part2` 20M) ve `CMDLINE <= 589 B`.
<!-- STATUS-2026-12-21-END -->
> - **Derleme / Test Aşamasında:** Temiz `1544`–`1562` (`1545-mixslots` unnest donması yüzünden çıkarıldı, `1551` `mediaserverd` RAM limiti dahil, CI `50786459519` yeşil); `2011-tulip-defaults` (36 altın ayar kernel varsayılanı, `CMDLINE` 552 B → 124 B); `2012-tulip-shot12-vfe1` (gerçek 12 MP `4032x3024` + `0xB0000000` tampon + VFE1 ön/arka GRBG `0x9c`/`0xca`).
> - **Çalışmayan / Eksik / Bilinen Sınırlar:** Bluetooth (`bt=0`, sıradaki hedef `BT-PLAN.md` / `reason=1201`); Kamera NRF/HDR (`LVMetal.cache` yeni `2dba212` `spv2ir3` ile yeniden derlenecek); VFE1 donanım still (`lv_vfe_still=1`, `2012` ile canlı test bekliyor); Portre modu (`1549`–`1560`, öncelik dışı); On-device IPA yükleyici (`/Applications/`, planlandı); ABL 35 MB boot sınırı (`ul-part1` `libOSMesa` 35M + `ul-part2` 20M) ve `CMDLINE <= 589 B`.
<!-- STATUS-2026-12-21-END -->

> - **Derleme / Test Aşamasında:** Temiz `1544`–`1562` (`1545-mixslots` unnest donması yüzünden çıkarıldı, `1551` `mediaserverd` RAM limiti dahil, CI `50786459519` yeşil); `2011-tulip-defaults` (36 altın ayar kernel varsayılanı, `CMDLINE` 552 B → 124 B); `2012-tulip-shot12-vfe1` (gerçek 12 MP `4032x3024` + `0xB0000000` tampon + VFE1 ön/arka GRBG `0x9c`/`0xca`).
> - **Çalışmayan / Eksik / Bilinen Sınırlar:** Bluetooth (`bt=0`, sıradaki hedef `BT-PLAN.md` / `reason=1201`); Kamera NRF/HDR (`LVMetal.cache` yeni `2dba212` `spv2ir3` ile yeniden derlenecek); VFE1 donanım still (`lv_vfe_still=1`, `2012` ile canlı test bekliyor); Portre modu (`1549`–`1560`, öncelik dışı); On-device IPA yükleyici (`/Applications/`, planlandı); ABL 35 MB boot sınırı (`ul-part1` `libOSMesa` 35M + `ul-part2` 20M) ve `CMDLINE <= 589 B`.
<!-- STATUS-2026-12-21-END -->

> Bu rehber günlük kullanım içindir. Teknik detaylar `HANDOFF.md`, yama kuralları `xnu/README.md`,
> genel durum `README.md` dosyalarında.

---

## 1. Tek komut (en sık kullanılan)

WSL'de:

```bash
FLASH=1 bash ~/ios-tulip/tools/mk.sh
```

Ne yapar, sırayla:

1. `git pull` (main)
2. GitHub Release'ten **`latest`** payload zip'ini indirir (login gerekmez)
3. **iPhone 8** payload'ı ile boot imajını kurar
4. `C:\Users\emint\tulip.img` olarak kopyalar (**isim hep aynı**)
5. `FLASH=1` ise fastboot ile yazar ve reboot eder

Telefon **fastboot** modunda olmalı (ses kısma + güç).

### Çıktı örneği

```
READY: /home/emint/tulip-wide-w750-2341.img
WIN:   C:\Users\emint\tulip.img
Flash: C:\platform-tools\fastboot.exe flash boot C:\Users\emint\tulip.img
       C:\platform-tools\fastboot.exe reboot
```

`Flash:` satırını **kopyala-yapıştır** — cmd veya PowerShell'de doğrudan çalışır
(WSL yolu değil, Windows yolu yazar).

Yalnızca üretmek için (`FLASH=1` olmadan):

```bash
bash ~/ios-tulip/tools/mk.sh                          # yalnızca üret (flash yok)
FLASH=1 bash ~/ios-tulip/tools/mk.sh                  # üret + flash
```

---

## 2. Üç branch ile çalışırken

Her branch kendi release tag'ine yayınlar:

| Branch | Release tag'i |
|---|---|
| `main` | `latest` |
| `gpu-test` | `latest-gpu-test` |
| diğer | `latest-<branch>` |

```bash
FLASH=1 bash ~/ios-tulip/tools/mk.sh              # main (dokunmatik/arayüz)
FLASH=1 bash ~/ios-tulip/tools/mk.sh "" "" gpu-test   # GPU işi
```

İmaj yolu **hep aynı** (`C:\Users\emint\tulip.img`), Windows komutu hiç değişmez:

```powershell
C:\platform-tools\fastboot.exe flash boot C:\Users\emint\tulip.img
C:\platform-tools\fastboot.exe reboot
```

> Yeni branch ilk kez kullanılacaksa CI'da bir kez derlenmeli:
> ```bash
> gh workflow run xnu-tulip.yml -R EminT01/ios-tulip --ref <branch>
> ```

---

## 3. Ek boot-arg vererek

İlk argüman `EXTRA` (ek boot-arg), ikincisi payload adı, üçüncüsü branch.

```bash
# dokunma logu aç
FLASH=1 bash ~/ios-tulip/tools/mk.sh "tulipnvtlog=1 sweetlog=1"

# USB denemesi (Gemini/Claude'un işi)
FLASH=1 bash ~/ios-tulip/tools/mk.sh "sweetbattery=0 sweetlog=1 tulipusbd=2 tulipusbrpm=12 tulipusbwatch=120"

# 30 Hz ekran (dokunma en stabil)
FLASH=1 bash ~/ios-tulip/tools/mk.sh "sweetfb_hz=30"

# iPhone XR boyutu
FLASH=1 bash ~/ios-tulip/tools/mk.sh "" tulip-wide-xr
```

Payload adları: `tulip-wide-w750` (varsayılan, iPhone 8), `tulip-wide-s2`, `tulip-wide-xr`,
`tulip-wide-se`, `tulip-wide`, `tulip-s2`, `tulip-xr`, `tulip`.

---

## 4. Varsayılan profil (değiştirmen gerekmez)

`mk.sh` → `mkboot.sh` şunları **otomatik** koyar:

| Ayar | Değer | Neden |
|---|---|---|
| payload | `tulip-wide-w750` | gerçek iPhone 8 ADT → kırmızı bar yok |
| `sweetfb_hz` | 60 | ekran tavanı |
| `fb_threads` | 6 | render paralelliği |
| `tulipfb_top` | 88 | panel dikey kaydırma (ölçülmüş) |
| `touchi2c` | 1 µs | I2C okuma 0.79 ms |
| `touchfingers` | 2 | okuma 13 bayt |
| `touchpoll` | 1000 | 1 ms poll |
| `touchprio` | 60 | poll thread önceliği |
| `sweetbattery` | 0 | SPMI pil okuması boot'u donduruyor |
| `sweetvolhome` | 1 | ses kısma = Home (fiziksel tuş yok) |
| `vincefb_fill` | 1 | ekran genişliğine yay |

**Kullanma:** `touchcpu` (thread_bind race → dokunma ölür), `touchspin` (CPU'yu yer).
**Log yok:** `sweetlog`/`tulipnvtlog`/`tulipfbtime` verilmezse hiçbir log maliyeti olmaz.

---

## 5. Flash yolları

**A. Fastboot (normal):**
```powershell
C:\platform-tools\fastboot.exe flash boot C:\Users\emint\tulip.img
C:\platform-tools\fastboot.exe reboot
```

> `mkboot.sh` çıktısındaki `Flash:` satırı bu komuttur; kopyala-yapıştır yeter.

**B. Fastboot bozulduysa (`AdbWriteEndpointSync failed`) — recovery + dd:**
```powershell
C:\platform-tools\adb.exe push C:\Users\emint\tulip.img /tmp/boot.img
C:\platform-tools\adb.exe shell "md5sum /tmp/boot.img"     # PC tarafıyla karşılaştır
C:\platform-tools\adb.exe shell "dd if=/tmp/boot.img of=/dev/block/mmcblk0p58 bs=4096"
C:\platform-tools\adb.exe shell sync
C:\platform-tools\adb.exe reboot
```

**C. Fastboot tamamen takıldıysa:**
1. Güç 15 sn (kapat)
2. USB'yi çıkar
3. Ses Yukarı + Güç → OrangeFox
4. OrangeFox açıldıktan **sonra** USB'yi tak
5. Yol B

---

## 6. Log okuma (gerektiğinde)

Log sadece `sweetlog=1` verildiğinde yazılır → SYSTEM bölümü (`mmcblk0p61`), 4 MiB ring.

### Tek komut: log'u Windows'a indir

Telefon **recovery**'de (OrangeFox), kablo takılı. WSL'de:

```bash
LOGWIN=/mnt/c/Users/emint/log.txt
adb.exe -s 55d1d6d0 exec-out "dd if=/dev/block/mmcblk0p61 bs=4096 count=1025 2>/dev/null" \
  | strings -a > "$LOGWIN"
echo "$LOGWIN"
```

`C:\Users\emint\log.txt` oluşur — Notepad'de açabilirsin.

### Sadece dokunma / ekran / USB satırları

```bash
adb.exe -s 55d1d6d0 exec-out "dd if=/dev/block/mmcblk0p61 bs=4096 count=1025 2>/dev/null" \
  | strings -a | grep -E "TULIP|panic" > /mnt/c/Users/emint/log-tulip.txt
```

### Hazır script (repoda)

```bash
bash ~/ios-tulip/tools/log-pull.sh          # -> C:\Users\emint\log.txt + log-tulip.txt
bash ~/ios-tulip/tools/log-pull.sh 55d1d6d0 # seri numarası vererek
```

Yararlı satırlar:
- `TULIP NVT RATE: mean X ms (Y Hz)` → dokunma hızı
- `TULIP NVT STAT: ... gapmax N over50 N` → poll aç kalıyor mu
- `TULIP FB TIME: ticks N shown M -> F fps` → gerçek ekran FPS
- `TULIP USB: ...` → USB durumu
- `TULIP NVT: i2c half bit X us, Y slots per poll` → dokunma ayarları
- `panic` / `TULIP PANIC` → çökme varsa

---

## 7. Hızlı sorun giderme

| Belirti | Çözüm |
|---|---|
| Kırmızı bar geri geldi | iPhone 8 dışı payload kullanılmış; `NAME` argümanını boş bırak |
| Dokunmatik çalışmıyor | `touchcpu`/`touchspin` verilmiş olabilir; ikisini de kaldır |
| Ekran köşede küçük / yarım | `tulipfb_w=750 tulipfb_h=1334` eksik (eski `mkboot.sh`); `git pull` yap |
| `no DESKTOP-XXXX.payload in the zip` | Eski `mkboot.sh`; `git pull` yap |
| `adb offline` | USB çıkar-tak, ya da telefon açıkken USB takma (recovery açıldıktan sonra tak) |
| Boot etmiyor, fastboot'a düşüyor | Önceki imajı geri yaz: `FLASH=1 bash tools/mk.sh` |
| `latest-XXXX release'i yok` | `FLASH=1` argüman olarak yazılmış; `FLASH=1 bash tools/mk.sh` şeklinde başa al |
| Build başarısız | `gh run list` → `gh run view <id> --log-failed \| grep -E "error:"` |

---

## 8. Sorun giderme — ayrıntılı (gerçekten yaşananlar)

Bu bölümdeki her satır bu projede **bizzat** karşılaşılmış bir sorun ve çözümüdür.

### 9.1 USB / ADB ile ilgili (en sık)

| Belirti | Sebep | Çözüm |
|---|---|---|
| `adb devices` boş, ama PnP'de cihaz var | iOS'un USB sürücüsü bozuk bir durum bırakıyor | Telefonu **kapat** → USB'yi **çıkar** → OrangeFox aç → **açıldıktan sonra** USB'yi tak |
| `adb offline` | Aynı sebep; endpoint yanıt vermiyor | USB çıkar-tak, `adb kill-server` + 5 s bekle |
| `AdbWriteEndpointSync failed (121/31)` | fastboot oturumu takıldı | `fastboot reboot-bootloader`, 15–20 s bekle, tekrar dene; 2–3 denemede bir geçer |
| fastboot hiç cevap vermiyor (`< waiting for device >` ama PnP'de var) | bootloader hang | Güç 15 s → ses kısma + güç ile tekrar fastboot; USB başka porta |
| `Bilinmeyen USB Aygıtı (VID_0000&PID_0002)` | iOS USB gadget yarım enumerate | **beklenen durum**; bu iOS açıkken normal, log/USB işi Gemini'nin tarafında |
| Recovery'de `no such device` (mount) | OrangeFox'ta HFS+ sürücüsü yok | HFS+ imajı WSL'de mount et, recovery'de mount etmeye çalışma |

**Altın kural:** USB'yi **recovery açıldıktan sonra** tak. iOS açıkken takılan kablo, sonraki
bootloader/recovery oturumunu da bozuyor.

### 9.2 Dokunmatik ile ilgili

| Belirti | Sebep | Çözüm |
|---|---|---|
| Kısa dokunuş uzun basış sayılıyor | (çözüldü) yazılım I2C yavaştı | güncel kernel; `touchi2c=1 touchfingers=2` varsayılan |
| Dokunmatik **arada sırada** hiç çalışmıyor | `touchcpu=N` → `thread_bind` + `thread_block` yarışı | **`touchcpu` kaldır** (varsayılan artık yok) |
| Dokunmatik uçtu, ekran 50+ Hz | ekran Hz ↑ → dokunma Hz ↑ (≈2.6×) → 150 Hz donanım sınırı | `sweetfb_hz=60` (varsayılan) veya `30` |
| Dokunma titrek, `failed` sayısı artıyor | `touchi2c` çok küçük | `touchi2c=2` veya `3` dene (varsayılan 1) |
| 3+ parmak jesti çalışmıyor | `touchfingers=2` | `touchfingers=4` (okuma uzar, hız düşer) |

### 9.3 Ekran ile ilgili

| Belirti | Sebep | Çözüm |
|---|---|---|
| Görüntü **köşede küçük** | `tulipfb_w=750 tulipfb_h=1334` eksik → kernel 1125×2436 sanıyor | `git pull` (mkboot artık otomatik ekliyor) |
| Kırmızı `rdar:45025538` bar | payload iPhone X (`D22AP`) | `NAME` verme; varsayılan `tulip-wide-w750` |
| Ekran 88 px aşağıda/ortada | `tulipfb_top` | varsayılan **88**; `-N` yukarı kaydırır |
| Ekranda log satırları akıyor | `tulipnvtlog=1` / `sweetfb_noconsole` yok | log arg verme; gerekiyorsa `sweetfb_noconsole=1` |
| Ekran siyah, ama sistem çalışıyor | `sweetfb_noconsole` + konsol kapalı | konsol için `sweetfb_noconsole` kaldır; ekran için `vincefb_fill=1` kontrol et |
| 60 Hz ayarı fark yaratmıyor | `fFlushTicks`: 31–59 arası değerler 60 gibi çalışır | beklenen; gerçek FPS'i `tulipfbtime=1` ile ölç |

### 9.4 Kilit ekranı / Home

| Belirti | Çözüm |
|---|---|
| "Ana ekran düğmesine bas" diyor | `home-button-type=1` (iPhone 8) → **ses kısma = Home** (`sweetvolhome=1`, otomatik) |
| Ses kısma Home gibi çalışmıyor | `sweetvolhome=1` var mı bak |
| Kilit ekranı jestle açılmıyor | iPhone 8 modunda jest yok; ses kısma kullan (`home-button-type=2` bar'ı geri getirir) |

### 9.5 Log ile ilgili

| Belirti | Sebep | Çözüm |
|---|---|---|
| `log.txt` boş / `TULIPLOG01` yok | imaj `sweetlog=1` olmadan boot edilmiş | `EXTRA="sweetlog=1"` ile üret |
| `total 0, seq 0` okunuyor | boot sırasında flush tamamlanmadan recovery'ye geçilmiş | cihazı aç, **60 s bekle**, sonra recovery |
| Log ring içeriği eski boot'tan | aynı sebep | bekleyip tekrar çek |
| fastboot'tan log çekmek | mümkün değil | recovery + `adb` (`tools/log-pull.sh`) |

---

## 9. Öğrenilen dersler (teknik)

### Yama / CI
- **`diff -U0` asla kullanma.** Context'siz yama sadece satır numarasına bakar; CI'da satırlar
  kayınca blok yanlış fonksiyona düşer ve **derlemede** patlar (0257'de oldu).
- Her yeni yama, **kendinden önceki tüm yamalar uygulanmış** ağaçtan üretilmeli
  (`-U3`, her iki yanda 3 sağlam çıpa satırı).
- Doğrulama üçlüsü: `patch -p1 --forward --dry-run` → gerçek apply → `git apply --check`
  (temiz ağaçta). Sonra `grep -n` + `sed -n` ile satırların **gerçekten doğru yerde** olduğunu gözle.
- BSD katmanı bazı `kern/sched.h` sabitlerini göremez (`BASEPRI_*` → `MACH_KERNEL_PRIVATE`
  arkasında). 0442 bu yüzden CI'da patladı: sabitler yerine literal kullan.
- `git apply` `bsd/conf/files` gibi paylaşılan listelerde ağaçtan ağaca farklı → yeni `.c`
  dosyasını `tulip_sdhci.c` içinden `#include` et.
- **Push'tan önce `git branch --show-current` kontrol et.** Yerel checkout iki kez `gpu-test`'e
  kaydı ve dokunmatik işi yanlış dala gitti.
- Push + manuel dispatch iki koşu birbirini iptal edebilir → birini iptal et.
- GitHub 502, kodla ilgisiz build hatası verebilir → yeniden çalıştır.

### Performans / teşhis
- **Ölçmeden optimize etme.** Dokunma sorununun "CPU" olduğu sanıldı; gerçek sebep yazılım
  I2C'nin 50 µs yarım bit gecikmesiydi (65 bayt × 9 bit = ~90 ms).
- 12 Hz → 65–129 Hz: `touchi2c=1` + `touchfingers=2` + `touchpoll=1000`. Okuma 791 µs.
- `gapmax` / `over50` sayaçları poll thread'inin aç kalıp kalmadığını söyler.
- Ekran Hz ↑ tek başına UI'yı hızlandırmaz: gerçek FPS `backboardd`'ın kare üretmesine bağlı
  (`TULIP FB TIME: ticks N shown M`). Asıl kazanç **GPU**'da.

### Log altyapısı
- Konsol logu **SYSTEM** bölümünün başında (`mmcblk0p61`, `TULIPLOG01`, 4 KiB header + 4 MiB ring).
  Eski `sweet-log-pull.sh` (userdata sonu okur) bu proje için **yanlış**.
- `sweetlog=1` yoksa (0459) `tulip_log_append` hiç çalışmaz → ek yük yok.
- `tulipnvtlog=1` olmadan `TULIP NVT` satırı basılmaz (0455/0456); 0458 printf'lerin konsolu
  zorla açmasını engelledi.

### BelWeb / araç tuzağı
- PowerShell `"..."` içindeki `$`, `$(...)`, `|`, `\\\"`, `'...;...'` yutulur → **script dosyası yaz**,
  `wsl -d Ubuntu -e bash /mnt/c/.../x.sh` ile çalıştır.
- `$PATH` / `$USER` benzeri değişkenler de yutulur: `export PATH=...` satırını script'e koy.
- WSL `~/Downloads` ≠ `C:\Users\...\Downloads` → Windows dosyası için `/mnt/c/Users/...` kullan.
- `NAME` adlı ortam değişkeni Windows'tan (`COMPUTERNAME`) sızar → `mkboot.sh` artık geçersiz
  payload adını görüp varsayılana düşüyor.

---

## 10. Cihaz bilgileri (referans)

| Ne | Değer |
|---|---|
| Seri | `55d1d6d0` |
| fastboot | `18D1:D00D` (Google bootloader) |
| recovery | OrangeFox R10.1_3, `adb devices` → `recovery` |
| boot | `/dev/block/mmcblk0p58` |
| userdata | `/dev/block/mmcblk0p64` |
| SYSTEM (log) | `/dev/block/mmcblk0p61` |
| Fastboot portu | bazen bozuluyor → recovery + `dd` garantili yol |

---

## 11. Komut kopya-kâğıdı

```bash
# imaj üret + flash (main)
FLASH=1 bash ~/ios-tulip/tools/mk.sh

# gpu-test branch
FLASH=1 bash ~/ios-tulip/tools/mk.sh "" "" gpu-test

# logsuz, sadece üret
bash ~/ios-tulip/tools/mk.sh

# loglu üret (ekranda görünmez)
NAME=tulip-wide-w750 EXTRA="sweetlog=1" bash ~/ios-tulip/tools/mkboot.sh \
  /mnt/c/Users/emint/Downloads/tulip-payload.zip

# log çek (recovery'de)
bash ~/ios-tulip/tools/log-pull.sh

# CI'yi elle tetikle
gh workflow run xnu-tulip.yml -R EminT01/ios-tulip --ref main

# CI durumu
gh run list -L 3

# release tag'leri
gh release list -R EminT01/ios-tulip
```

```powershell
# flash (Windows)
C:\platform-tools\fastboot.exe flash boot C:\Users\emint\tulip.img
C:\platform-tools\fastboot.exe reboot

# recovery'ye geç
C:\platform-tools\fastboot.exe reboot recovery
```
