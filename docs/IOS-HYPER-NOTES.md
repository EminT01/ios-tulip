# melvincarroz/ios-hyper — Tulip (iOS 16.7.16) Referans Notlari

Kaynak: https://github.com/melvincarroz/ios-hyper (SM8850 / iOS 27 portu; cogu userland bileseni iOS 16.5 cikisli ve CommCenter/SPU/FairPlay olmadan calisiyor).

## 1. Hemen Isimize Yarayacaklar
- **Pusula & CoreMotion (`components/sensors/motion.m`):** `CMMotionManager`, `CMAltimeter` ve `CLLocationManager` heading (`+headingAvailable`, `-startUpdatingHeading`, `didUpdateHeading:`) hook'layip kernel sysctl'lerinden (`hw.sensors.sample`, `hw.sensors.mag`) Madgwick fuzyonu + egim telafili pusula uretiyor. Tulip'te ADSP `smgr` verisi sysctl ile verilip uyarlanabilir.
- **Dusuk Guc Modu (`components/power/sb_lowpower.c`, 63 satir):** `com.apple.system.lowpowermode` bildirimini dinleyip kernel sysctl'e aktariyor; Tulip `2047` PSCI cekirdek kapatma ve CPU/GPU kismaya baglanabilir.
- **GPS / `locationd` Pil (`components/location/locsim.m`):** 1 Hz yerine 2 sn kontrol + yalnizca fix degisince basma + iceride 60 sn yenileme.

## 2. 4G (`2046`) RX Sonrasi Hucresel Userland Paketi (CommCenter'siz)
- **Durum Cubugu Sinyal + Operator + LTE (`components/statusbar/sb_cellular.c`):** `STStatusBarOverridesStatusDomainPublisher` (`cellularEntry`) ile tum ekranlarda gercek sinyal/LTE cubugu.
- **Ayarlar > Hucresel & Denetim Merkezi (`components/cellular/cellular.m`):** `PSCapabilityManager` (`cellular-data`, `personal-hotspot`) hook'lari ile yerel Hucresel menusu ve CC butonu.
- **Mesajlar SMS (`components/sms/inject_sms.m`):** QMI WMS -> `/dev/...` -> `imagent` (`CTMessage`) + `MessagesBlastDoorService` sandbox bypass.
- **VoLTE Arama (`components/calls/inject_calls.m`):** `callservicesd` icine `CXInProcessCallSource` (`com.apple.coretelephony`).

## 3. Gunluk Kullanim Bonuslari
- **Ana Ekrandan IPA Kurma:** `components/installer/sb_installer.m` + `installerd.m`
- **On Kamera Face ID (`Vision` `VNCreateFaceprintRequest`):** `components/faceid/faceunlockd.m` + `faceid.m`
- **iPhone Saklama Alani fix:** `components/storage/storage_sizes.c`
- **AirPods Pop-up / AirPlay / USB Lockdown:** `components/bluetooth/airpods_card.m`, `components/airplay/inject_airplay.c`, `components/usb/inject_lockdown.m`

## 4. Tulip'e Uymayanlar
- `drivers/board/` SM8850 suruculeri (`adreno_gen8`/Turnip, `Peach*` WCN7880 Wi-Fi/AirDrop, `camera_sm8850`, `ipa.c` v5, `soccp`, `ufs`, UEFI/DSU dual-boot).
