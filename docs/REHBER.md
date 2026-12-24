# REHBER — `main` Günlük Derleme, Paketleme ve Flash Rehberi

> Güncel proje durumu: [README → Status](../README.md#status)

> Bu rehber aktif **`main`** dalı (16K Gold + 4K Silver, Adreno 509 GPU, Wi-Fi, Ses,
> Safari çalışan sürüm) içindir. Teknik arka plan için [HANDOFF.md](HANDOFF.md), Safari düzeltmesi
> için [docs/SAFARI-BLACK-SCREEN-FIX.md](SAFARI-BLACK-SCREEN-FIX.md), yama kuralları için
> [xnu/README.md](xnu/README.md) dosyalarına bak.
>
> Eski 4K `VINCE` dalı (`old-main`) referans olarak dokunulmadan saklanmaktadır.

## 0. Sıfırdan Başlayanlar İçin

1. **Stok `boot.img`:** Cihazın `boot` bölümünden yedek al (`shim-tulip/build.py` ilk argümanı).
2. **Vendor firmware (`--fw`):** `vendor/firmware` içinden şu dosyaları bir klasöre koy: `a512_zap.mdt`, `a512_zap.b00`, `a512_zap.b01`, `a512_zap.b02`, `a530_pm4.fw`, `a530_pfp.fw`, `sns.reg`.
3. **iOS 16.7.16 HFS+ Rootfs:** iPhone X (`20H392`) IPSW'sinden `ios-root.yml` ile journaled HFS+ imajı üret, bağlayıp `sudo python3 tools/sweet-root-fixes.py <mnt>` çalıştır ve `userdata`'ya flaşla (**Android verilerini siler**).
4. **CI çıktıları:** Actions'ta `xnu-tulip-mixed.yml` (`kernel.development.sweet`) ve `userland-lavender.yml` (`topaz-userland`) çalıştır.

## 1. İmaj Üretme (WSL)

Tüm donanım `2011` varsayılanlarıyla aktiftir (**boot imajı ≤ 35 MB**). İlk kurulumda `topaz-userland` iki parçada (`ul-p1`: `libOSMesa.8.dylib`, `ul-p2`: kalanlar) `--userland` ile kurulup sonra `--userland` olmadan (~20 MB) paketlenir:

~~~bash
K=kernel.development.sweet
C="debug=0xc serial=3 keepsyms=1 rd=ufsroot0 ufsrw=1 rootrw=1 wdt=-1 unentitled_ios_sim_launch=1 ignition_level=1 wdt_test=no_user_checkin launchd_unsecure_cache=1 topaz_inject=/usr/lib/libtopaz-inject.dylib,mediaserverd,Preferences,mediaanalysisd,photoanalysisd"
python3 tools/mkpayload_tulip.py "$K" tools/tulip-mixed-gpu-cam-bt.adt /tmp/t.p --fw /mnt/c/vendor-fw --cmdline "$C"
python3 shim-tulip/build.py "$HOME/boot.img" shim-tulip/tools /tmp/t.p
cp -v shim-tulip/out/tulip-boot-16k.img /mnt/c/Users/<USER>/tulip.img
~~~

> Stok saatler: `lv_cpu_max_l=94 lv_silver_lmax=84` · Log: `sweetlog=1`

## 2. Flash Etme (Windows CMD)

Telefon **fastboot** modundayken (Ses Kısma + Güç):

```cmd
C:\platform-tools\fastboot.exe flash boot C:\Users\<USER>\tulip.img
C:\platform-tools\fastboot.exe reboot
```

### Fastboot takılırsa (`AdbWriteEndpointSync failed`) — Recovery + `dd` (Windows CMD)

```cmd
C:\platform-tools\adb.exe push C:\Users\<USER>\tulip.img /tmp/boot.img
C:\platform-tools\adb.exe shell "md5sum /tmp/boot.img"
C:\platform-tools\adb.exe shell "dd if=/tmp/boot.img of=/dev/block/mmcblk0p58 bs=4096"
C:\platform-tools\adb.exe shell sync
C:\platform-tools\adb.exe reboot
```

### Fastboot hiç yanıt vermiyorsa
1. Güç tuşuna 15 sn basılı tut (kapat).
2. USB kablosunu **çıkar**.
3. Ses Yukarı + Güç ile recovery'ye (OrangeFox / TWRP) gir.
4. Recovery açıldıktan **sonra** USB'yi tak ve yukarıdaki `dd` yolunu uygula.

## 3. Rootfs Kurulumu / Sıfırlama (Gerektiğinde)

Rootfs (`ios16-root-fixed.simg`) bir kez `userdata` bölümüne yazılır (**`userdata` silinir**; `efs`, `persist`, `modem` bölümlerine asla dokunma):

```cmd
C:\platform-tools\fastboot.exe flash userdata C:\Users\<USER>\ios16-root-fixed.simg
```

Rootfs hazırlama özeti (WSL):
1. `.github/workflows/ios-root.yml` ile iPhone X `16.7.16` (`20H392`) HFS+ imajını üret.
2. `tools/sweet-root-fixes.py` ile `dyld_shared_cache_arm64.07` (`0xa1640`) yamasını ve `com.apple.remotemanagementd` kaydını uygula.
3. `img2simg ios16-root-fixed.img ios16-root-fixed.simg` ile sparse imaja çevir.


> **Journaled HFS+ zorunludur:** Rootfs mutlaka journaled HFS+ olmalıdır; cihazda boot edilmiş bir HFS+ bölümüne Linux'tan `fsck.hfsplus` veya `mount -o rw,force` **uygulama**.

> **Safari / MobileGestalt uyarısı:** Eski `P3` ADT ile açılmış bir rootfs'te `com.apple.MobileGestalt.plist` içinde `P3` önbelleklenir ve Safari siyah kalır. `tulip-mixed-gpu-cam-bt.adt` (`sRGB`) ile temiz `ios16-root-fixed.simg` flaşladığında sorunsuz çalışır.

## 4. Çekirdek Logu (`kmsg`) Çekme (Windows CMD)

Telefon **recovery** (TWRP / OrangeFox) modundayken:

```cmd
C:\platform-tools\adb.exe shell "dd if=/dev/block/bootdevice/by-name/userdata son 16 MB (`SWEETLOG` ring, `sweetlog=1` ile) 2>/dev/null | strings" > C:\Users\<USER>\kmsg.txt
```

## 5. GitHub Actions Derlemeleri (WSL)

```bash
# Çekirdek derle (main)
gh workflow run xnu-tulip-mixed.yml -R EminT01/ios-tulip --ref main

# Userland derle (lavender-gpu / mesa / metal)
gh workflow run userland-lavender.yml -R EminT01/ios-tulip --ref main

# Son koşuları listele
gh run list -R EminT01/ios-tulip -L 5
```

## 6. Hızlı Sorun Giderme

| Belirti | Sebep | Çözüm |
|---|---|---|
| Açılışta anında fastboot'a geri atıyor | Boot imajı ABL **35 MB** sınırını aşmış (kernel + `libOSMesa` tek pakette) | İlk kurulumda `--userland` iki parçada (`ul-p1`/`ul-p2`) kur; günlük imajı `--userland` olmadan (~20 MB) üret |
| Safari sayfa alanı tamamen siyah | ADT `artwork-display-gamut=P3` veya eski `MobileGestalt` önbelleği | Güncel `tulip-mixed-gpu-cam-bt.adt` (`sRGB`) kullan + temiz `ios16-root-fixed.simg` flaşla (veya `com.apple.MobileGestalt.plist` sil) |
| Açılışta `libOSMesa.8.dylib` dyld hatası | Payload `--userland` olmadan paketlenmiş | `mkpayload_tulip.py` komutuna `--userland "$UDIR"` ekle |
| `mkpayload_tulip.py` cmdline hatası / boot-arg kesilmesi | `CMDLINE > 588` bayt | `echo -n "$CMDLINE" \| wc -c` ile 588 bayt altında tut |
| `adb offline` veya `adb devices` boş | iOS açıkken USB takılı kalmış | Kapat → USB çıkar → Recovery aç → **sonra** USB tak |
| `AdbWriteEndpointSync failed` | Fastboot oturumu takıldı | `fastboot reboot-bootloader` veya Recovery + `dd` |
| Recovery'de HFS+ mount hatası | Recovery'de HFS+ sürücüsü yok | Sadece ilk kurulum öncesi temiz imajı Linux'ta düzenle; boot edilmiş kirli HFS+ imaja Linux'ta `fsck.hfsplus`/`rw` yapma |

## 7. Cihaz Referans Tablosu

| Bileşen | Değer |
|---|---|
| Cihaz / SoC | Xiaomi Redmi Note 6 Pro (`tulip`), SDM636, Adreno 509 |
| Seri | `<SERIAL>` |
| `boot` bölümü | `/dev/block/mmcblk0p58` |
| `userdata` bölümü | `/dev/block/mmcblk0p64` |
| `kmsg` konumu | `userdata` `son 16 MB (`SWEETLOG` ring, `sweetlog=1` ile)` |
| `TULIP_KA` | `0x48000000` |

## 8. Akıcılık ve Pil İçin iOS Ayarları

- **Duvar kağıdı:** Canlı / Astronomi / Hava Durumu yerine **sabit fotoğraf veya düz renk** seç (`PosterBoard` yükünü keser).
- **Widget'lar:** Ana Ekran ve Bugün sayfasındaki Takvim, Hava Durumu ve Siri widget'larını kaldır (`CalendarWidgetEx` ~%13 CPU yer).
- **Siri & Arama:** `Ayarlar → Siri ve Arama` altında tüm **Öneriler** anahtarlarını kapat.
- **Erişilebilirlik:** `Saydamlığı Azalt` (GPU blur yükünü düşürür) ve isteğe bağlı `Hareketi Azalt` aç.
- **Arka plan:** `Genel → Arka Planda Uygulama Yenile` → Kapalı.

- **Uygulama kurulumu (`TulipIPA.app`):** Safari'den şifresiz `.ipa` indir (veya doğrudan URL gir) → **TulipIPA** → **Select .ipa File**.
