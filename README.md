# LineageOS 21 (Android 14) for Samsung Galaxy Tab A7 Lite LTE (`SM-T225` / `gta7lite`)

Custom Android 14 (LineageOS 21) device tree, Samsung IMS (VoLTE + SMS-over-IP + CS/NAS SMS) framework patches, tablet stereo/call audio & backlight overlays, and Dockerized x86_64 build pipeline for the **Samsung Galaxy Tab A7 Lite LTE (`SM-T225`)**.

## Hardware Baseline
* **SoC:** MediaTek Helio P22T (`MT8768T` / `mt6765`, 8x Cortex-A53)
* **RAM:** 3 GB (2 GB ZRAM + PSI LMKD)
* **Display:** 800×1340 @ 60 Hz (`tvdpi`, 213 dpi, `lcd-backlight` max `255`, corner radius `23px`)
* **Kernel:** Linux `4.19.191` (`aarch64`, stock baseline `T225XXSBEYE4`)
* **Telephony:** MediaTek `rild` (`IRadio@1.5` + Samsung `ISehRadio@2.2` / `ISehChannel/imsd`)
* **Audio:** `mt-snd-card` dual stereo speakers (no earpiece — calls route to speakers/headset)

## Repository Structure
```text
lineage-gta7lite/
├── build.sh                          # One-command LineageOS 21 build script (Linux x86_64)
├── run-docker-build.sh               # Docker wrapper for Linux x86_64 hosts
├── docker/Dockerfile                 # Ubuntu 22.04 x86_64 build container
├── local_manifests/gta7lite.xml      # Repo local manifest
├── patches/
│   ├── frameworks_base/
│   │   ├── apply_ims_patches.py      # Sem* shims + SettingsProvider "package" column support
│   │   └── samsung_shims/            # 8 Samsung Sem* Java shim classes for com.sec.imsservice
│   └── frameworks_opt_telephony/
│       └── apply_sms_patches.py      # CS/NAS outgoing SMS fallback for Samsung RIL
└── device/samsung/gta7lite/
    ├── BoardConfig.mk                # SM-T225 mt6765, dynamic partitions, AVB, prebuilt kernel
    ├── device.mk                     # Tablet characteristics, stereo audio, Samsung IMS stack
    ├── lineage_gta7lite.mk           # Product makefile & A14 T225XXSBEYE4 fingerprint
    ├── recovery.fstab                # Recovery/OTA partition table for mka bacon zip packaging
    ├── system.prop                   # Single-SIM VoLTE/IMS, PowerHAL log filter, 3 GB LMK tuning
    ├── proprietary-files.txt         # RIL, Samsung IMS, audio, firmware & .ko module list
    ├── configs/
    │   ├── init/                     # imsd.rc & multiclientd.rc
    │   ├── permissions/              # privapp-permissions-com.sec.imsservice.xml
    │   └── vintf/                    # framework_manifest_vndk31.xml
    ├── overlay/                      # Backlight (0–255), rounded corners (23px), VoLTE/SMS flags
    └── sepolicy/private/             # SELinux rules for imsd <-> hal_telephony_server & mountpoints
```

## How to Build (Linux x86_64)
AOSP/LineageOS 21 requires a **Linux x86_64** build machine (~350 GB disk, 16–32+ GB RAM or swap).

1. **Clone / update on your Linux x86_64 build box:**
   ```bash
   git clone https://github.com/prakashdivyy/lineage-gta7lite.git
   cd lineage-gta7lite
   ```
2. **Run the build (native or Docker):**
   ```bash
   # Native Linux x86_64
   ./build.sh

   # Or inside Docker
   ./run-docker-build.sh
   ```
3. **Useful build environment flags:**
   * `SKIP_SYNC=1 ./build.sh` — skip `repo sync` for fast incremental rebuilds.
   * `BUILD_VARIANT=user ./build.sh` — build a `user` image instead of `userdebug`.
   * `JOBS=4 ./build.sh` — override parallel compile jobs.

## Flashing
`mka bacon` outputs both a flashable zip (`lineage-21.0-*-UNOFFICIAL-gta7lite.zip`) and individual partition images (`system.img`, `system_ext.img`, `product.img`, `vendor.img`, `odm.img`, `boot.img`) in `out/target/product/gta7lite/`:

* **Full install / update (TWRP):** Sideload `lineage-21.0-*-UNOFFICIAL-gta7lite.zip` in TWRP (with `vbmeta_disabled.tar` flashed for AVB bypass).
* **Fast incremental flash (`fastbootd`):** Flash the updated dynamic partitions directly (include `vendor.img` when vendor configs like `audio_policy_configuration.xml` change):
  ```bash
  fastboot flash system system.img
  fastboot flash system_ext system_ext.img
  fastboot flash product product.img
  fastboot flash vendor vendor.img
  ```
