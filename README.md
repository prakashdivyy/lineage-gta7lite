# LineageOS 21 (Android 14) for Samsung Galaxy Tab A7 Lite LTE (`SM-T225` / `gta7lite`)

Custom Android 14 (LineageOS 21) device tree, Samsung IMS (VoLTE + SMS-over-IP) framework shims, tablet stereo audio & backlight overlays, and Dockerized x86_64 build pipeline for the **Samsung Galaxy Tab A7 Lite LTE (`SM-T225`)**.

## Hardware Baseline
* **SoC:** MediaTek Helio P22T (`MT8768T` / `mt6765`, 8x Cortex-A53)
* **RAM:** 3 GB
* **Display:** 800×1340 @ 60 Hz (`tvdpi`, 213 dpi, `lcd-backlight` max `255`, corner radius `23px`)
* **Kernel:** Linux `4.19.191` (`aarch64`, stock baseline `T225XXSBEYE4`)
* **Telephony:** MediaTek `rild` (`IRadio@1.5` + Samsung `ISehRadio@2.2` / `ISehChannel/imsd`)
* **Audio:** `mt-snd-card` dual stereo speakers

## Repository Structure
```text
lineage-gta7lite/
├── build.sh                          # One-command LineageOS 21 build script (Linux x86_64)
├── docker/Dockerfile                 # Ubuntu 22.04 x86_64 build container
├── local_manifests/gta7lite.xml      # Repo local manifest
├── patches/frameworks_base/
│   ├── apply_ims_patches.py          # Injects Sem* classes & .sem*() methods into frameworks/base
│   └── samsung_shims/                # 8 Samsung Sem* Java shim classes for com.sec.imsservice
└── device/samsung/gta7lite/
    ├── BoardConfig.mk                # SM-T225 mt6765, dynamic partitions, AVB, prebuilt kernel
    ├── device.mk                     # Tablet characteristics, stereo audio, Samsung IMS stack
    ├── lineage_gta7lite.mk           # Product makefile
    ├── system.prop                   # VoLTE/IMS & 3 GB RAM LMK tuning
    ├── proprietary-files.txt         # RIL, Samsung IMS, audio, firmware & .ko module list
    ├── configs/init/imsd.rc          # Native init service for /system/bin/imsd
    ├── overlay/                      # Backlight (0–255), rounded corners (23px), VoLTE/SMS flags
    └── sepolicy/private/             # SELinux rules for imsd <-> imsservice <-> ISehChannel
```

## How to Build (Cloud Linux x86_64)
AOSP/LineageOS 21 requires a **Linux x86_64** build machine (~350 GB disk, 32+ GB RAM).

1. **Push this repo to GitHub:**
   ```bash
   git add .
   git commit -m "Initial LineageOS 21 device tree and Samsung IMS shims for SM-T225"
   git remote add origin https://github.com/<YOUR_USER>/lineage-gta7lite.git
   git push -u origin main
   ```
2. **On your x86_64 Linux build box (or inside `docker/Dockerfile`):**
   ```bash
   git clone https://github.com/<YOUR_USER>/lineage-gta7lite.git
   cd lineage-gta7lite
   ./build.sh
   ```
3. **Populate proprietary blobs (`vendor/samsung/gta7lite/` & `device/samsung/gta7lite-kernel/`):**
   Copy the extracted blobs listed in `device/samsung/gta7lite/proprietary-files.txt` (from your local `device_dump/` and stock `T225XXSBEYE4` `super.img.lz4`) and `kernel` + `dtb` + `dtbo.img` before running `mka bacon`.

## Flashing
Flash the resulting `system.img` / LineageOS zip via TWRP `fastbootd` with AVB disabled (`vbmeta_disabled.tar`).
