# About this project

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

## What is it, really

`ios-tulip` runs Apple's open-source Darwin kernel — XNU, the same kernel that
sits under iOS and macOS — on a 2018 mid-range Android phone.

Not in a VM. Not emulated. On the metal: the Redmi Note 6 Pro's own CPU, its own
memory controller, its own interrupt controller, its own flash storage.

The phone does not know it is running Apple's kernel. Nothing is flashed
permanently to begin with: the phone boots the usual way, `fastboot` hands the
kernel a RAM image, and the phone is back to Android on the next reboot.

## Why would anyone do this

The short answer: because nobody had, on this chip.

The longer answer is that this is how you learn what an operating system
actually is. Reading about page tables and interrupt controllers teaches you
about as much as reading about swimming. You learn it when the kernel panics
four lines into boot and you have to find out why.

Every wall in this project was a real question with a real answer:

- The kernel printed nothing and died. Why? Because a boot argument turned
  panics into a debugger path that contained a single instruction this CPU
  cannot execute.
- The kernel said it had no random seed. Why? Because the device tree pointer
  was a virtual address and the kernel was reading it before its page tables
  existed.
- The kernel could not find its interrupt controller. Why? Because the early
  page tables mapped the kernel and the framebuffer but not the one gigabyte
  of memory-mapped I/O the controller lives in.

None of that is in any book. It is in the logs.

## How it is put together

The kernel is Apple's. Everything around it is ours: the loader that hands the
kernel its memory, the device tree that describes this particular phone, the
payload format, the drivers for chips Apple never wrote a driver for.

And underneath, a patch series that is a record of what three other ports got
right — one for the kernel core, one for the boot chain, one for the storage —
adapted to this phone's numbers. The README has the table.

## Who

A single-person research effort, with a lot of help from the people who did the
same thing first on other phones, and from Apple, who publish the kernel.

If you are reading this because you want to do the same on your own device:
start with the README, keep the patch series in order, and build the tools
that let you see what the kernel is doing before you build anything else.
That last part is the whole trick.

## What this is not

It is not a way to run iOS apps on Android. It is not a daily driver. It is not
finished. A phone that boots a kernel is a long way from a phone that shows a
lock screen — the kernel is the beginning of the work, not the end of it.

It is a bench. The kernel runs, the hardware answers, and every line of output
is something we put there and can explain.
