# REHBER — `tulip-16k-mixed` Günlük Derleme, Paketleme ve Flash Rehberi

<!-- STATUS-2026-12-21-START -->
> **Güncel Proje Durumu (2026-12-21 — Aktif dal: `tulip-16k-mixed`)**
> - **Çalışanlar (Canlı Doğrulandı):** iOS 16.7.16 (`20H392`, D22AP) 16K Gold + 4K Silver (`TOPAZ_MIXED`); XTRM CPU OC Gold **2.457 GHz** (`2008`, `L=128`) + Silver **2.016 GHz** (`2009`, `L=96/105`); Adreno 509 GPU + A509 ECO fix (`c440c7f`, `430 MHz`, `2dba212` `LVMetal`/Mesa); **Arka (`S5K2L7`) + Ön (`S5K3T1`) Kamera video & fotoğraf çekim/kayıt** (`LVMC0003` boş cache ile beyaz-negatif çözüldü); WCN3990 Wi-Fi; TAS2557 Ses (`audio_ios=1`); Ekran 60Hz + Backlight; Safari; Haptics; Temiz journaled HFS+ (`2007`, `22747 MiB`); Saat UTC+3 `Europe/Istanbul` (`2010` v2).
> - **Derleme / Test Aşamasında:** Temiz `1544`–`1562` (`1545-mixslots` unnest donması yüzünden çıkarıldı, `1551` `mediaserverd` RAM limiti dahil, CI `50786459519` yeşil); `2011-tulip-defaults` (36 altın ayar kernel varsayılanı, `CMDLINE` 552 B → 124 B); `2012-tulip-shot12-vfe1` (gerçek 12 MP `4032x3024` + `0xB0000000` tampon + VFE1 ön/arka GRBG `0x9c`/`0xca`).
> - **Çalışmayan / Eksik / Bilinen Sınırlar:** Bluetooth (`bt=0`, sıradaki hedef `BT-PLAN.md` / `reason=1201`); Kamera NRF/HDR (`LVMetal.cache` yeni `2dba212` `spv2ir3` ile yeniden derlenecek); VFE1 donanım still (`lv_vfe_still=1`, `2012` ile canlı test bekliyor); Portre modu (`1549`–`1560`, öncelik dışı); On-device IPA yükleyici (`/Applications/`, planlandı); ABL 35 MB boot sınırı (`ul-part1` `libOSMesa` 35M + `ul-part2` 20M) ve `CMDLINE <= 589 B`.
<!-- STATUS-2026-12-21-END -->
> - **Derleme / Test Aşamasında:** Temiz `1544`–`1562` (`1545-mixslots` unnest donması yüzünden çıkarıldı, `1551` `mediaserverd` RAM limiti dahil, CI `50786459519` yeşil); `2011-tulip-defaults` (36 altın ayar kernel varsayılanı, `CMDLINE` 552 B → 124 B); `2012-tulip-shot12-vfe1` (gerçek 12 MP `4032x3024` + `0xB0000000` tampon + VFE1 ön/arka GRBG `0x9c`/`0xca`).
> - **Çalışmayan / Eksik / Bilinen Sınırlar:** Bluetooth (`bt=0`, sıradaki hedef `BT-PLAN.md` / `reason=1201`); Kamera NRF/HDR (`LVMetal.cache` yeni `2dba212` `spv2ir3` ile yeniden derlenecek); VFE1 donanım still (`lv_vfe_still=1`, `2012` ile canlı test bekliyor); Portre modu (`1549`–`1560`, öncelik dışı); On-device IPA yükleyici (`/Applications/`, planlandı); ABL 35 MB boot sınırı (`ul-part1` `libOSMesa` 35M + `ul-part2` 20M) ve `CMDLINE <= 589 B`.
<!-- STATUS-2026-12-21-END -->

> Bu rehber aktif **`tulip-16k-mixed`** dalı (16K Gold + 4K Silver, Adreno 509 GPU, Wi-Fi, Ses,
> Safari çalışan sürüm) içindir. Teknik arka plan için [HANDOFF.md](HANDOFF.md), Safari düzeltmesi
> için [docs/SAFARI-BLACK-SCREEN-FIX.md](docs/SAFARI-BLACK-SCREEN-FIX.md), yama kuralları için
> [xnu/README.md](xnu/README.md) dosyalarına bak.
>
> Eski 4K `VINCE` dalı (`main`) referans olarak dokunulmadan saklanmaktadır.

## 1. İmaj Üretme (WSL)

GitHub Actions'tan indirdiğin `kernel.development.sweet` ve `topaz-userland` klasörleriyle
`~/ios-tulip` içinde boot imajını üret:

```bash
cd ~/ios-tulip

K=kernel-out-sync1454/xnu-tulip-mixed-kernel/kernel.development.sweet
UDIR=userland-out-sync1454/topaz-userland

CMDLINE="debug=0xc serial=3 keepsyms=1 rd=ufsroot0 ufsrw=1 rootrw=1 unentitled_ios_sim_launch=1 ignition_level=1 wdt_test=no_user_checkin launchd_unsecure_cache=1 wdt=-1 sweetfb_hz=60 cpus=8 lv_silver_lmax=96 lv_silver_dvfs=1 lv_mix_e=1 lv_mix_auto=1 lv_mix_slots=65536 sweetkeys=1 sweetbl=1 modem=1 wifi=1 adsp=1 audio=1 audio_ios=1 lv_stall=8 gpu=1 lv_gpu_dvfs=1 lv_gpu_hi=430 lv_gpu_dvfs_up=35 lv_cpu_mv_2208=1000 lv_isp=0 lv_ave=0"

# Uzunluk kontrolü (<= 484 bayt olmalı)
echo -n "$CMDLINE" | wc -c

# Payload + boot.img üret
python3 tools/mkpayload_tulip.py "$K" tulip-mixed-gpu.adt payload.bin \
  --fw /mnt/c/vendor-fw --userland "$UDIR" --cmdline "$CMDLINE"

TULIP_KA=0x48000000 python3 shim-tulip/build.py \
  '/mnt/c/Users/emint/Desktop/boot.img' shim-tulip/tools payload.bin

cp shim-tulip/out/tulip-boot-16k.img /mnt/c/Users/emint/tulip.img
```

> **Notlar:**
> - `CMDLINE` **≤ 484 bayt** olmalıdır (`mkpayload_tulip.py` sonuna ` lv_fwpa=0x42840000` ekler, toplam sınır 503 bayt).
> - `--userland "$UDIR"` parametresini mutlaka ver; verilmezse `libOSMesa.8.dylib` eksikliğinden açılışta dyld çöker.

## 2. Flash Etme (Windows CMD)

Telefon **fastboot** modundayken (Ses Kısma + Güç):

```cmd
C:\platform-tools\fastboot.exe flash boot C:\Users\emint\tulip.img
C:\platform-tools\fastboot.exe reboot
```

### Fastboot takılırsa (`AdbWriteEndpointSync failed`) — Recovery + `dd` (Windows CMD)

```cmd
C:\platform-tools\adb.exe push C:\Users\emint\tulip.img /tmp/boot.img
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
C:\platform-tools\fastboot.exe flash userdata C:\Users\emint\ios16-root-fixed.simg
```

Rootfs hazırlama özeti (WSL):
1. `.github/workflows/ios-root.yml` ile iPhone X `16.7.16` (`20H392`) HFS+ imajını üret.
2. `~/sweet-root-fixes.py` ile `dyld_shared_cache_arm64.07` (`0xa1640`) yamasını ve `com.apple.remotemanagementd` kaydını uygula.
3. `img2simg ios16-root-fixed.img ios16-root-fixed.simg` ile sparse imaja çevir.

> **Safari / MobileGestalt uyarısı:** Eski `P3` ADT ile açılmış bir rootfs'te `com.apple.MobileGestalt.plist` içinde `P3` önbelleklenir ve Safari siyah kalır. `tulip-mixed-gpu.adt` (`sRGB`) ile temiz `ios16-root-fixed.simg` flaşladığında sorunsuz çalışır.

## 4. Çekirdek Logu (`kmsg`) Çekme (Windows CMD)

Telefon **recovery** (TWRP / OrangeFox) modundayken:

```cmd
C:\platform-tools\adb.exe shell "dd if=/dev/block/bootdevice/by-name/userdata bs=4096 skip=5830650 count=1025 2>/dev/null | strings" > C:\Users\emint\kmsg.txt
```

## 5. GitHub Actions Derlemeleri (WSL)

```bash
# Çekirdek derle (tulip-16k-mixed)
gh workflow run xnu-tulip-mixed.yml -R EminT01/ios-tulip --ref tulip-16k-mixed

# Userland derle (lavender-gpu / mesa / metal)
gh workflow run userland-lavender.yml -R EminT01/ios-tulip --ref tulip-16k-mixed

# Son koşuları listele
gh run list -R EminT01/ios-tulip -L 5
```

## 6. Hızlı Sorun Giderme

| Belirti | Sebep | Çözüm |
|---|---|---|
| Safari sayfa alanı tamamen siyah | ADT `artwork-display-gamut=P3` veya eski `MobileGestalt` önbelleği | Güncel `tulip-mixed-gpu.adt` (`sRGB`) kullan + temiz `ios16-root-fixed.simg` flaşla (veya `com.apple.MobileGestalt.plist` sil) |
| Açılışta `libOSMesa.8.dylib` dyld hatası | Payload `--userland` olmadan paketlenmiş | `mkpayload_tulip.py` komutuna `--userland "$UDIR"` ekle |
| `mkpayload_tulip.py` cmdline hatası / boot-arg kesilmesi | `CMDLINE > 484` bayt | `echo -n "$CMDLINE" \| wc -c` ile 484 bayt altında tut |
| `adb offline` veya `adb devices` boş | iOS açıkken USB takılı kalmış | Kapat → USB çıkar → Recovery aç → **sonra** USB tak |
| `AdbWriteEndpointSync failed` | Fastboot oturumu takıldı | `fastboot reboot-bootloader` veya Recovery + `dd` |
| Recovery'de HFS+ mount hatası | Recovery'de HFS+ sürücüsü yok | İmajı WSL'de `mount -t hfsplus -o loop,rw,force` ile düzenle |

## 7. Cihaz Referans Tablosu

| Bileşen | Değer |
|---|---|
| Cihaz / SoC | Xiaomi Redmi Note 6 Pro (`tulip`), SDM636, Adreno 509 |
| Seri | `55d1d6d0` |
| `boot` bölümü | `/dev/block/mmcblk0p58` |
| `userdata` bölümü | `/dev/block/mmcblk0p64` |
| `kmsg` konumu | `userdata` `bs=4096 skip=5830650 count=1025` |
| `TULIP_KA` | `0x48000000` |
