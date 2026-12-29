# Adreno 509 > 430 MHz (`465–588 MHz`) Aşırı Detaylı Kök Neden Analiz Raporu — `tulip` (SDM636)

## 1. Problem Özeti ve Canlı Telemetri Kanıtları

`tulip` (SDM636, Adreno 509, `bin=0x5a`) üzerinde native iOS 16.7.16 (`TOPAZ_MIXED`) çalışırken:

- **430 MHz (`PLL0/2`, `pllL=44`) ve altı:** `2039` 4-step governor (`150 / 200 / 300 / 430 MHz`) altında, hatta **`-100 mV` CX undervolt** (`lv_gfx_lvl=0x100`, `cx=904→804 mV`, `mx=948→904 mV`) ile dahi %100 kararlı.
- **465 MHz ve üstü (`465 / 588 MHz`):**
  - GPU kilitlenmiyor veya reset yemiyor (**`rec 0/0`**).
  - CPU çekirdekleri, kernel ve ses akışı kesintisiz çalışmaya devam ediyor.
  - Buna karşılık **`dsi_video_mode` ekranda yatay kayma (H-sync rolling), yırtılma ve kararma** başlıyor.
- **Canlı `/api/oc` + Boot Log Özeti:**
  - `cx=900mV mx=948mV ma=0 ldo=0 bin=0x5a pllL=44`
  - `ddr=2112MHz bus=snoc:266/cnoc:133/per:100/mm:465/agg:266MHz`
  - Boot logunda dikkat çeken kritik satır: **`TULIP MDP VBIF: ac 0->0 d0 0x2828->0x2828`** (aşağıda DTB verisiyle kıyaslandığında çok önemli bir ipucu veriyor).

## 2. Android `VenoomOc_Tulip_DarkEdition` (`tulip.dtb`) Donanım Referans Tablosu

`VenoomOc_Tulip_DarkEdition` kernel'ının kendi `tulip.dtb` dosyasından doğrudan çıkarılan, 465–588 MHz'in Android'de çalışırken kullandığı tam donanım haritası:

### 2.1. Güç Rayları ve Regülatörler (`gfx@5065000` & `cpr4-ctrl@05061000`)

- **`vdd-supply` (`/regulator-gfx-stub`):** Fiziksel olarak ayrı bir PMIC buck yok; GPU doğrudan **`VDD_CX` (`pm660l_s3_level`, `0x10..0x180`)** ve **`VDD_MX` (`pm660l_s5_level`, `0x10..0x180`)** raylarını **`MMSS / MDP5 / DSI`** ile paylaşır.
- **`mem-acc-supply` (`0x01fcf004`, bit 0):** `qcom,corner-acc-map = [0x1, 0x0]`. Corner 1–3 (`160–370 MHz`) için `1`, Corner 4–7 (`465–750 MHz`) için **`0`** yazar (bizde `/api/oc` `ma=0` ile zaten doğru konumda).
- **`msm_gfx_ldo` (`0x0506e000`):** `qcom,cpr-corner-allow-ldo-mode = [0, 0, 0, 0, 0, 0, 0]` ve `qcom,cpr-corner-allow-closed-loop = [0, 0, 0, 0, 0, 0, 0]` — yani Android'de bile tüm kademelerde LDO ve kapalı-çevrim CPR4 kapalı, doğrudan açık-çevrim `CX` corner kullanılıyor (`ldo=0`).

### 2.2. `cpr4-ctrl@05061000` + `kgsl-3d0@5000000` Tam OPP & Bus Tablosu

| Corner | Frekans | CPR Floor / Ceiling | `CX` (`s3_level`) | `mem_acc` (`0x1fcf004`) | `kgsl` Bus Case (`IB`) |
| --- | --- | --- | --- | --- | --- |
| 1 | `160 MHz` | `424 / 505 mV` | `0x40` | `1` (`bit0=1`) | Case 3 (`800 MB/s`) |
| 2 | `266 MHz` | `424 / 565 mV` | `0x40` | `1` (`bit0=1`) | Case 3 (`800 MB/s`) |
| 3 | `370 MHz` | `516 / 645 mV` | `0x80` | `1` (`bit0=1`) | Case 8 (`3,072 MB/s`) |
| **4** | **`465 MHz`** | **`572 / 645 mV`** | **`0xc0`** | **`2` (`bit0=0`)** | **Case 9 (`4,068 MB/s`)** |
| **5** | **`588 MHz`** | **`632 / 790 mV`** | **`0x100`** | **`2` (`bit0=0`)** | **Case 10 (`5,184 MB/s`)** |
| 6 | `647 MHz` | `664 / 845 mV` | `0x140` | `2` (`bit0=0`) | Case 11 (`5,412 MB/s`) |
| 7 | `750 MHz` | `990 / 990 mV` | `0x180` | `2` (`bit0=0`) | Case 13 (`7,216 MB/s`) |

*(Not: SDM636 bin-5 tablosu `qcom,gpu-pwrlevels-5` tam olarak `19 → 160 → 266 → 370 → 465 → 588 MHz` adımlarını tanımlar. Bizde `430 MHz` bile `cx=900 mV` ile çalıştığına göre voltaj tavanı Android'in 588 MHz tavanının (`790 mV`) çok üstündedir.)*

### 2.3. `mdss_mdp@c900000` ve `VBIF@c9b0000` Donanım Parametreleri (`tulip.dtb`)

- **MDP5 Core Clock Tavanı:** `qcom,max-clk-rate = 412.5 MHz` (`0x18964020`).
- **MDP5 Bus Vektörü:** 2 paralel yol (`src=22` ve `src=23` → `dst=512`), toplam **`6,600,000 KB/s` (`6.6 GB/s`)** (`per-pipe max = 3.1 GB/s`).
- **VBIF Sabit Ayarları:** **`qcom,vbif-settings = [0xac, 0x8040, 0xd0, 0x2828]`** (`VBIF + 0xac = 0x8040`, `VBIF + 0xd0 = 0x2828`).
- **VBIF QoS Remap:** `rt-setting = [1, 2, 2, 2]`, `nrt-setting = [1, 1, 1, 1]`.
- **Per-Pipe Panic / Danger-Safe LUT:** `qcom,mdss-per-pipe-panic-luts = [0xf, 0xffff, 0xfffc, 0xff00]`.
- **Default OT (Outstanding Transaction) Limitleri:** `ot-rd-limit = 0x20`, `ot-wr-limit = 0x20`.

## 3. Denenen ve Elenen Tüm Müdahaleler

| Deney / Yama | Ne Değiştirildi? | Gözlemlenen Sonuç | Çıkarım |
| --- | --- | --- | --- |
| **CX / MX Corner (`0x180`)** | `rwcx` / `rwmx` max corner (`~900–948 mV`) | 465 MHz'te yine yatay kayma / kararma | Statik voltaj yetersizliği **elendi** (Android 588 MHz için `632–790 mV` istiyor). |
| **`mem_acc` (`0x1fcf004`) + LDO** | `ma=0`, `ldo=0` | Sonuç değişmedi | `mem_acc` ve LDO **elendi** (Android DTB ile zaten birebir aynı). |
| **`2038` (`lv_gpu_pll1=1`)** | `GPU_PLL0` yerine `GPU_PLL1` kullanımı | Sonuç değişmedi | `PLL0` VCO bozukluğu tek başına **elendi**. |
| **DDR / NoC OC (`2028`)** | DDR `2112 MHz`, `mm:465 / snoc:266 / agg:266 MHz` | Sonuç değişmedi | Salt toplam DDR bant genişliği yetersizliği **elendi**. |
| **`2037` (`lv_mdp_qos=1`)** | MDP5 VBIF/QoS müdahalesi | Boot logda **`VBIF: ac 0->0 d0 0x2828->0x2828`**; yatay kayma sürdü | `VBIF+0xac` değeri Android'in `0x8040`'ına geçmemiş (veya read-only/yanlış clock-gate anında yazılmış)! |

## 4. Kalan 5 Derin Kök Neden Hipotezi (En Olasıdan En Zayıfa)

### Hipotez A — `GPUCC` (`0x05065000`) Fabry/Alpha-PLL Programlama & `GFX3D` Clock-Switch Hatası (Çok Yüksek Olasılık)

- `430 MHz` (`pllL=44`, `19.2 × 44.8 / 2`), ABL'nin açılışta halihazırda kilitleyip bıraktığı `GPU_PLL0` VCO ayarını veya basit bölen değişimini kullanır.
- `465 MHz` (`930 MHz / 2` veya `465 MHz / 1`) ve `588 MHz` (`1176 MHz / 2` veya `588 MHz / 1`) için `GPU_PLL0` / `GPU_PLL1` **Alpha-PLL `CONFIG_CTL`, `USER_CTL` (`POST_DIV`), `TEST_CTL` ve VCO frekans bandı** yeniden programlanır.
- Eğer `GFX3D_CFG_RCGR` (`gpucc`) geçiş sırasında önce güvenli ara kaynağa (`GPLL0 = 300/600 MHz`) park edilmeden PLL VCO/L değeri canlı değiştiriliyorsa, ya da `GPUCC` çıkışında glitch/overclocked VCO oluşuyorsa, GPU'nun paylaşımlı **`CX` + `BIMC` + `MMSS`** köprüsüne anlık gürültü/AXI kilitlenmesi bindirir.
- Daha da kritik nokta: `588 MHz`'in `1176 MHz / 2` yerine yanlış `POST_DIV` ile **`930–1176 MHz`** (gerçek 2x hız) olarak gitmesi durumunda bile GPU bir süre `rec 0/0` kalıp bellek veri yolunu boğabilir — `pllL` ve `USER_CTL` bitlerinin gerçek çıkış frekansının `clk_measure` / GCC debug mux ile doğrulanması şarttır.

### Hipotez B — `VBIF+0xac` (`0` vs `0x8040`) + `MDP5` Panic/Danger-Safe LUT ve `MMSS_MDP_CLK` Eksikliği (Yüksek Olasılık)

- Boot logundaki **`TULIP MDP VBIF: ac 0->0 d0 0x2828->0x2828`** satırı çok çarpıcı: Android `tulip.dtb` açıkça **`VBIF + 0xac = 0x8040`** (`VBIF_IN_RD_LIM_CONF` / arb / clock-gating ayarı) istiyor, fakat bizde `0` okunup `0` kalmış.
- Ayrıca `tulip.dtb` MDP5 için **`per-pipe-panic-luts = [0xf, 0xffff, 0xfffc, 0xff00]`**, **`vbif-qos-rt = [1, 2, 2, 2]`** ve **`default-ot-rd/wr-limit = 0x20`** tanımlar.
- Bizim `SweetFramebuffer` ABL'nin `cont-splash` (açılış logosu) durumunda bıraktığı **düşük `MMSS_MDP_CLK`** (ör. `150–200 MHz`, oysa DTB tavanı `412.5 MHz`) ve eksik `danger/safe/panic` LUT'larıyla çalışıyorsa, GPU 465 MHz'e çıkıp `4+ GB/s` burst çektiğinde MDP5'in scanout FIFO'su anlık boşalır (**underrun**).

### Hipotez C — Paylaşımlı `VDD_CX` Rayında Dinamik Gerilim Çökmesi (`dV/dt` Droop)

- GPU ile `MDP5 + DSI0 PHY/Controller` aynı **`pm660l_s3` (`VDD_CX`)** buck rayından beslenir.
- `430 → 465/588 MHz` geçişinde GPU'nun anlık akım sıçraması, `VDD_CX` hattında mikrosaniyelik gerilim çökmesine (droop) yol açıp **`DSI0` yüksek hızlı HS-clock / PHY PLL** kilidini bozabilir (`dsi_video_mode` bu tür anlık faz kaymalarına aşırı duyarlıdır).
- Android'de `qcom,gpu-quirk-dp2clockgating-disable = true` (DTB'de var) ve `kgsl` güç-geçiş sıralaması bu akım sıçramasını yumuşatır; bizde `dp2clockgating` veya `PM660L S3` PWM/PFM zorlama modu (auto-PFM'den forced-PWM'e geçiş) kontrol edilmedi.

### Hipotez D — `BIMC` / `MNOC_HF` RPM Bus Arbitrasyonu

- Android'de `kgsl` 465 MHz'te `bus=9` (`4.07 GB/s`), 588 MHz'te `bus=10` (`5.18 GB/s`) oy verirken, `mdss_mdp` aynı anda `src=22/23` üzerinden `6.6 GB/s` gerçek-zamanlı (RT) öncelik oyu tutar.
- XNU tarafında bu dinamik RPM `msm-bus` arbitrasyonu olmadan GPU'nun artan `AXI` okuma/yazma trafiği, `MNOC` (Multimedia NoC) üzerinde MDP5'in satır tamponu (line buffer) okumalarını geciktirebilir.

### Hipotez E — `dsi_video_mode` Panelde Underrun Recovery Yokluğu

- `tulip`'in `NT36672A` / `FT8719` paneli **`video mode`** çalışır (`qcom,mdss-dsi-panel-max-error-count = 3`). Command mode panellerde (kendi GRAM'ı olan) tek bir gecikmiş kare fark edilmezken, video mode'da **tek bir 2 µs'lik FIFO boşalması** panelin dahili H-sync sayacını kaydırır ve ekran kalıcı olarak yana kaymış (rolling) görünür.
- Android `mdss_dsi` sürücüsü `MDP5_INTF_UNDERRUN` kesmesi geldiğinde DSI + MDP5 hattını sıfırlayıp senkronu geri toplar; `SweetFramebuffer`'da bu otomatik kurtarma mekanizması yoktur.

## 5. İleride Tekrar Açılırsa Kesin Teşhis Protokolü (4 Net Ölçüm)

Bir gün `588 MHz` dosyası tekrar açılırsa tahmine dayalı yama yazmak yerine şu 4 ölçümle kök neden **tek seferde %100** teşhis edilebilir:

1. **`MDP5_INTF_1_UNDERRUN_COUNT` (`0x0c900000 + INTF_1 + 0x248`) Okuması:**
   - 430 → 465 MHz geçişinde sayaç `0 → artıyorsa` sorun **%100 bellek/VBIF/MDP5 FIFO underrun** (Hipotez B/D).
   - Sayaç `0` kalıyorsa sorun **%100 DSI PHY / CX droop / PLL saat glitch'i** (Hipotez A/C).
2. **`GCC` Debug Clock Ölçümü (`measure_clk`):**
   - `465` ve `588 MHz` programlandıktan sonra `gpucc_gfx3d_clk`'nın gerçekten 465/588 MHz mi yoksa yanlış `POST_DIV` yüzünden 930/1176 MHz mi çıktığını donanım sayacıyla doğrulamak.
3. **`MMSS_MDP_CFG_RCGR` ve `VBIF+0xac` Kontrolü:**
   - ABL'nin bıraktığı gerçek `MDP5` saat frekansını okuyup `412.5 MHz`'e (DTB tavanı) yükseltmek ve `VBIF+0xac`'nin neden `0` kaldığını (`0x8040` yazılabilirliği / clock-enable) kontrol etmek.
4. **`PM660L S3` (`VDD_CX`) Forced-PWM Testi:**
   - `465 MHz` öncesi `VDD_CX` regülatörünü auto-PFM yerine forced-PWM moduna alıp `dV/dt` droop kaynaklı DSI PHY faz kaymasını elemek.

## 6. Kod Denetimi & `lv_gpu_cap=400` Testi (2026-12-29)
- **Speed Bin (`sdm660-gpu.dtsi`):** `0x5a = 430 MHz` (bu cihaz), `0x7a = 585 MHz`, `0x87 = 647 MHz`.
- **Düzeltmeler:** Kodda `GPLL0` parkı zaten var (PLL geçiş glitch'i elendi); `2037` yanlış offset yüzünden geri alındı (`f47ba70`); `5d4b45f` öncesi 465/510/588 testleri aslında 600 MHz çalıştırıyordu.
- **Ayırıcı Test (`lv_gpu_hi=465 lv_gpu_cap=400 lv_gpu_4step=0`):** `gpu=300/465MHz cx=900mV mx=948mV ma=0 pllL=48` — **ekran tertemiz!** `PLL0=930 MHz`, `MX=948 mV`, `ma=0` masum; bozulma yalnızca GPU mux'ı `GPLL0`'dan (300 MHz) `PLL0`'a (465 MHz) geçtiğinde başlıyor.
- **Doğru Teşhis Register'ları:** MDP5 `0x0c901014` (b26 underrun, b27 vsync; clear `0x0c901018`), DSI `0x0c99400c` (mask `0xcccc4409`).
