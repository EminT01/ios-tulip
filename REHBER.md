# REHBER — Tek Komutla İmaj Kurma ve Flash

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

## 8. Sık kullanılan komutlar

```bash
# CI'yi elle çalıştır
gh workflow run xnu-tulip.yml -R EminT01/ios-tulip --ref main

# Son build durumu
gh run list -L 3

# Release tag listesi
gh release list -R EminT01/ios-tulip
```
