# REHBER — `main` Sıfırdan Kurulum, Günlük Paketleme ve Flash Rehberi (TR)

> Güncel proje durumu: [README → Status](../README.md#status) · İngilizce rehber: [GUIDE.md](GUIDE.md) · Mühendislik notları: [HANDOFF.md](HANDOFF.md) · Yama kuralları: [xnu/README.md](../xnu/README.md)
>
> Bu rehber aktif **`main`** dalı (16K Gold + 4K Silver, Adreno 509 GPU, Wi-Fi, Bluetooth, Kamera, Ses, 3.5 mm jak, Titreşim, Safari çalışan sürüm) içindir.
> Eski 4K `VINCE` dalı (**`old-main`**) ilk çalışan CPU-render portun hatırası/referansı olarak dokunulmadan saklanmaktadır.

---

## 0. Sıfırdan Başlayanlar İçin (Ön Gereksinimler)

1. **Stok Android `boot.img`:** Cihazın mevcut Android `boot` bölümünden (`/dev/block/mmcblk0p58`) yedek al (`shim-tulip/build.py` ilk argüman olarak bunu ister).
2. **Vendor firmware (`--fw` klasörü):** Şu 7 dosyayı bir klasöre (ör. `/mnt/c/vendor-fw`) koy:
   - MIUI `vendor/firmware` içinden: `a512_zap.mdt`, `a512_zap.b00`, `a512_zap.b01`, `a512_zap.b02`, `a530_pm4.fw`, `a530_pfp.fw`.
   - Sensör kaydı `sns.reg`: cihazdan `/mnt/vendor/persist/sensors/sns.reg` (veya `/persist/sensors/sns.reg`) olarak çek **ya da** `python3 tools/mksnsreg.py /mnt/c/vendor-fw/sns.reg` komutuyla temiz üret.
   *(Wi-Fi, modem ve Bluetooth firmware'leri çekirdek tarafından doğrudan cihazın `modem` ve `bluetooth` bölümlerinden okunur.)*
3. **Journaled HFS+ Rootfs (zorunlu — tek komutla yerel üretim):**
   WSL / Linux üzerinde (~60 GB boş alan, `sudo` gerekir) `tools/build-ios-root-local.sh` çalıştır. Gerekli araçları (`apfs-fuse`, `hfsprogs`, `img2simg`) otomatik kurar, resmi iPhone X iOS 16.7.16 (`20H392`) IPSW'sini indirir (elinde varsa `IPSW=/yol/dosya.ipsw` verebilirsin), IM4P başlıklarını soyar, `mkiosroot.sh` + `sweet-root-tweaks.py` + `sweet-root-fixes.py` + `fsck` temizliğini yapıp `~/iosroot-build/ios16-root.simg` üretir:
   ```bash
   bash tools/build-ios-root-local.sh ~/iosroot-build
   ```
   Üretilen `ios16-root.simg` dosyasını `userdata`'ya bir kez flaşla (**Android verilerini siler**; bkz. Bölüm 3).
4. **Kernel & Userland dosyaları:** `kernel.development.sweet`, `tulip-mixed-gpu-cam-bt.adt`, `topaz-userland.zip` ve `tulip-ipa.zip` dosyalarını doğrudan [son GitHub Release](https://github.com/EminT01/ios-tulip/releases/latest) sayfasından indir — veya repoyu fork'layıp GitHub Actions'ta derle (`xnu-tulip-mixed.yml`, `userland-lavender.yml`, `tulip-ipa.yml`).

---

## 1. İmaj Üretme (WSL / Linux)

Tüm donanım varsayılanları `2011-tulip-defaults.patch` ile çekirdeğe gömülüdür (8 çekirdek, GPU 430 MHz, 60 Hz, Wi-Fi, Bluetooth, ses, 3.5 mm jak, kameralar, titreşim, 300 MHz + uV ekran kapalı bekleme).

- **Boot imajı mutlaka ≤ 35 MB olmalıdır.** 35 MB aşılırsa ABL bootloader açılışta anında fastboot'a geri atar.
- **`CMDLINE` ≤ 588 bayt olmalıdır** (`mkpayload_tulip.py` sonuna ` lv_fwpa=0x42840000` ekler, toplam sınır 607 bayt).
- **İlk kurulum (`--userland` iki parçada):** `kernel` + `libOSMesa.8.dylib` (17 MB) + diğer userland dosyaları tek imajda 35 MB'ı aşar. Temiz rootfs'te `topaz-userland.zip` ve `tulip-ipa.zip` ile `/tmp/ul-p1` ve `/tmp/ul-p2` klasörlerini hazırlayıp iki boot yap:
  ```bash
  mkdir -p /tmp/ul-p1 /tmp/ul-p2
  unzip -j topaz-userland.zip libOSMesa.8.dylib -d /tmp/ul-p1
  unzip -j topaz-userland.zip -x libOSMesa.8.dylib -d /tmp/ul-p2
  unzip -j tulip-ipa.zip TulipIPA TulipIPA.plist -d /tmp/ul-p2
  printf 'LVMC0003\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0' > /tmp/ul-p2/LVMetal.cache
  ```
  1. `mkpayload_tulip.py` komutuna `--userland /tmp/ul-p1` ekleyip paketle, `boot`'a flaşla ve bir kez aç (`libOSMesa.8.dylib` `/usr/lib`'e yazılır).
  2. `mkpayload_tulip.py` komutuna `--userland /tmp/ul-p2` ekleyip paketle, `boot`'a flaşla ve bir kez aç (`LVMetal`, `backboardd`, `libtopaz-*.dylib`, `liblv-camui.dylib`, `LVMetal.cache` ve `TulipIPA.app` kurulur).
  3. Sonrasında aşağıdaki günlük imajı **`--userland` olmadan** (~20 MB) kullan.

```bash
cd ~/ios-tulip
K=/path/to/kernel.development.sweet
C="debug=0xc serial=3 keepsyms=1 rd=ufsroot0 ufsrw=1 rootrw=1 wdt=-1 unentitled_ios_sim_launch=1 ignition_level=1 wdt_test=no_user_checkin launchd_unsecure_cache=1 topaz_inject=/usr/lib/libtopaz-inject.dylib,mediaserverd,Preferences,mediaanalysisd,photoanalysisd"

echo -n "$C" | wc -c   # <= 588 olmalı

python3 tools/mkpayload_tulip.py "$K" tools/tulip-mixed-gpu-cam-bt.adt /tmp/tulip.payload \
  --fw /mnt/c/vendor-fw --cmdline "$C"
TULIP_KA=0x48000000 python3 shim-tulip/build.py "$HOME/boot.img" shim-tulip/tools /tmp/tulip.payload
cp -v shim-tulip/out/tulip-boot-16k.img /mnt/c/Users/<USER>/tulip.img
ls -lh /mnt/c/Users/<USER>/tulip.img
```

> - **Stok SDM636 saatleri (varsayılan OC'yi kapatmak için):** `C` sonuna `lv_cpu_max_l=94 lv_silver_lmax=84` ekle.
> - **Disk konsol logunu açmak için (`SWEETLOG`):** `C` sonuna `sweetlog=1` ekle (`1602-nodisklog` nedeniyle varsayılan kapalıdır).
> - **ADT'yi sıfırdan üretmek istersen (opsiyonel):** iPhone X 16.7.16 IPSW'sinden `DeviceTree.d22ap.im4p` dosyasını `d22ap.adt` olarak çıkar ve `D22AP_ADT=~/d22ap.adt python3 tools/mkadt_tulip.py tulip.adt --xr` çalıştır.

---

## 2. Flash Etme (Windows CMD)

Telefon **fastboot** modundayken (**Ses Kısma + Güç**):

```cmd
C:\platform-tools\fastboot.exe flash boot C:\Users\<USER>\tulip.img
C:\platform-tools\fastboot.exe reboot
```

### Fastboot takılırsa (`AdbWriteEndpointSync failed`) — Recovery + `dd`

```cmd
C:\platform-tools\adb.exe push C:\Users\<USER>\tulip.img /tmp/boot.img
C:\platform-tools\adb.exe shell "md5sum /tmp/boot.img"
C:\platform-tools\adb.exe shell "dd if=/tmp/boot.img of=/dev/block/mmcblk0p58 bs=4096"
C:\platform-tools\adb.exe shell sync
C:\platform-tools\adb.exe reboot
```

### Fastboot hiç yanıt vermiyorsa
1. Güç tuşuna 15 sn basılı tut (zorla kapat).
2. USB kablosunu **çıkar**.
3. **Ses Yukarı + Güç** ile recovery'ye (OrangeFox / TWRP) gir.
4. Recovery açıldıktan **sonra** USB'yi tak ve yukarıdaki `dd` yolunu uygula.

---

## 3. Rootfs Kurulumu / Sıfırlama (Tek Seferlik)

`tools/build-ios-root-local.sh` ile üretilen `ios16-root.simg` bir kez `userdata` bölümüne yazılır (**Android `userdata` silinir**; `efs`, `persist`, `modem` bölümlerine asla dokunma):

```cmd
C:\platform-tools\fastboot.exe flash userdata C:\Users\<USER>\ios16-root.simg
```

> **Journaled HFS+ zorunludur:** Rootfs mutlaka journaled HFS+ olmalıdır (`2007-tulip-hfs-safe` + `lv_hfs_grow=1` sıfır hata ile çalışır). Cihazda bir kez boot edilmiş HFS+ bölümüne Linux'tan `fsck.hfsplus` veya `mount -o rw,force` **asla uygulama**.
>
> **Safari / `MobileGestalt` uyarısı:** Eski `P3` ADT ile açılmış bir rootfs'te `com.apple.MobileGestalt.plist` içinde `P3` önbelleklenir ve Safari siyah kalır. `tools/tulip-mixed-gpu-cam-bt.adt` (`sRGB`) ile temiz rootfs flaşladığında (veya `com.apple.MobileGestalt.plist` dosyasını sildiğinde) sorunsuz çalışır.

---

## 4. Çekirdek Logu (`SWEETLOG`) Çekme (Recovery + WSL)

Önce `CMDLINE` içine `sweetlog=1` ekleyip boot et, ardından TWRP / OrangeFox'a girip WSL'den `userdata` son 16 MB'ını çek:

```bash
/mnt/c/platform-tools/adb.exe exec-out 'P=/dev/block/bootdevice/by-name/userdata; S=$(blockdev --getsize64 "$P"); dd if="$P" bs=1048576 skip=$((S/1048576 - 16)) 2>/dev/null' > /tmp/sl.bin
```

---

## 5. GitHub Actions Derlemeleri (WSL)

```bash
gh workflow run xnu-tulip-mixed.yml -R EminT01/ios-tulip --ref main
gh workflow run userland-lavender.yml -R EminT01/ios-tulip --ref main
gh run list -R EminT01/ios-tulip -L 5
```

---

## 6. Hızlı Sorun Giderme

| Belirti | Sebep | Çözüm |
|---|---|---|
| Açılışta anında fastboot'a geri atıyor | Boot imajı ABL **35 MB** sınırını aşmış (kernel + `libOSMesa` tek pakette) | İlk kurulumda `--userland` iki parçada (`ul-p1`/`ul-p2`) kur; günlük imajı `--userland` olmadan (~20 MB) üret |
| Safari sayfa alanı tamamen siyah | Eski `P3` ADT veya eski `MobileGestalt` önbelleği | `tools/tulip-mixed-gpu-cam-bt.adt` (`sRGB`) kullan + temiz rootfs flaşla (veya `com.apple.MobileGestalt.plist` sil) |
| Açılışta `libOSMesa.8.dylib` dyld hatası | İlk kurulumda `--userland` verilmemiş | Günlük imaja geçmeden önce `ul-p1` + `ul-p2` bir kez kur |
| `CMDLINE` hatası / boot-arg kesilmesi | `CMDLINE > 588` bayt | `echo -n "$C" \| wc -c` ile 588 bayt altında tut |
| `adb offline` veya `adb devices` boş | iOS açıkken USB takılı kalmış | Kapat → USB çıkar → Recovery aç → **sonra** USB tak |
| `AdbWriteEndpointSync failed` | Fastboot oturumu takıldı | `fastboot reboot-bootloader` veya Recovery + `dd` |
| Recovery'de HFS+ mount hatası | Recovery'de HFS+ sürücüsü yok | Sadece ilk kurulum öncesi temiz imajı Linux'ta düzenle; boot edilmiş kirli HFS+ imaja Linux'ta `fsck.hfsplus`/`rw` yapma |

---

## 7. Cihaz Referans Tablosu

| Bileşen | Değer |
|---|---|
| Cihaz / SoC | Xiaomi Redmi Note 6 Pro (`tulip`), Qualcomm SDM636, Adreno 509, 3 GB RAM |
| `boot` bölümü | `/dev/block/mmcblk0p58` |
| `userdata` bölümü | `/dev/block/mmcblk0p64` |
| Çekirdek logu (`SWEETLOG`) | `userdata` son 16 MB (`sweetlog=1` ile) |
| `TULIP_KA` | `0x48000000` |

---

## 8. Akıcılık ve Pil İçin Önerilen iOS Ayarları

İlk kurulumdan sonra şu ayarlar SDM636 + 3 GB RAM üzerinde akıcılığı ve ekran açık pil süresini belirgin artırır:

- **Duvar kağıdı:** Canlı / Astronomi / Hava Durumu yerine **sabit fotoğraf veya düz renk** seç (`PosterBoard` yükünü keser).
- **Widget'lar:** Ana Ekran ve Bugün (sol sayfa) görünümündeki Takvim, Hava Durumu ve Siri widget'larını kaldır (`CalendarWidgetEx` tek başına ~%13 CPU tüketebilir).
- **Siri & Arama:** `Ayarlar → Siri ve Arama` altında tüm **Öneriler** anahtarlarını kapat.
- **Erişilebilirlik:** `Saydamlığı Azalt` (GPU blur yükünü azaltır) ve isteğe bağlı `Hareketi Azalt` aç.
- **Arka plan:** `Ayarlar → Genel → Arka Planda Uygulama Yenile` → **Kapalı**.

---

## 9. Uygulama Kurulumu (`TulipIPA.app`)

1. Safari'den **şifresiz (decrypted)** bir `.ipa` dosyası indir (veya doğrudan `https://.../app.ipa` URL'si kopyala).
2. Ana Ekrandan **TulipIPA** uygulamasını aç ve **Select .ipa File**'a dokun (Downloads/Documents klasörlerini otomatik tarar; istersen doğrudan URL'den de indirebilirsin).
3. Uygulama `/private/var/mobile/Applications/` içine açılıp Ana Ekrana otomatik kaydedilir.
