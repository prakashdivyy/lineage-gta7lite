#!/usr/bin/env bash
set -euo pipefail

# One-time surgical patcher for stock Samsung SM-T225 /vendor partition (run while tablet is in TWRP).
# Preserves the stock 607 MB Samsung /vendor intact and updates ONLY:
#   1. /vendor/lib64/libsec-ril.so                  (incoming SMS SetEnableUnsolResponse bypass)
#   2. /vendor/lib/hw/audio.bluetooth.default.so    (AOSP Bluetooth A2DP audio HAL + 8 AIDL deps)
#   3. Removes stock install-recovery.sh / recovery-from-boot.p / vendor_flash_recovery.rc (keeps TWRP)
#
# Usage:
#   ./patch-stock-vendor.sh [path-to-built-vendor-lib-dir]
#   Example: ./patch-stock-vendor.sh ~/lineage-21/out/target/product/gta7lite/vendor/lib

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RIL_SRC="$REPO_ROOT/vendor/samsung/gta7lite/proprietary/vendor/lib64/libsec-ril.so"
BT_LIB_DIR="${1:-}"

BT_DEPS=(
    libbluetooth_audio_session_aidl.so
    android.hardware.bluetooth.audio-V4-ndk.so
    android.hardware.audio.common-V3-ndk.so
    android.hardware.common-V2-ndk.so
    android.hardware.common.fmq-V1-ndk.so
    android.media.audio.common.types-V3-ndk.so
    libflatbuffers-cpp.so
    libfmq.so
    server_configurable_flags.so
)

if ! adb devices | awk 'NR>1 && $2=="recovery"' | grep -q .; then
    echo "ERROR: Tablet must be connected in TWRP recovery mode (adb devices should show 'recovery')." >&2
    exit 1
fi

if [ ! -f "$RIL_SRC" ]; then
    echo "ERROR: Patched libsec-ril.so not found at: $RIL_SRC" >&2
    exit 1
fi

adb shell 'mkdir -p /tmp/vendor_patch/lib /tmp/vendor_patch/lib64 /tmp/vendor_patch/hw'

echo "[1/3] Pushing patched libsec-ril.so..."
adb push "$RIL_SRC" /tmp/vendor_patch/lib64/libsec-ril.so

HAS_BT=0
if [ -n "$BT_LIB_DIR" ]; then
    BT_HAL="$BT_LIB_DIR/hw/audio.bluetooth.default.so"
    [ -f "$BT_HAL" ] || BT_HAL="$BT_LIB_DIR/audio.bluetooth.default.so"
    if [ ! -f "$BT_HAL" ]; then
        echo "ERROR: audio.bluetooth.default.so not found under $BT_LIB_DIR" >&2
        exit 1
    fi
    echo "[2/3] Pushing AOSP audio.bluetooth.default.so and dependencies..."
    adb push "$BT_HAL" /tmp/vendor_patch/hw/audio.bluetooth.default.so
    for dep in "${BT_DEPS[@]}"; do
        if [ ! -f "$BT_LIB_DIR/$dep" ]; then
            echo "ERROR: Missing dependency $BT_LIB_DIR/$dep" >&2
            exit 1
        fi
        if [ "$dep" = "server_configurable_flags.so" ]; then
            # Isolate VNDK-34 libbase.so as libbs34.so so stock VNDK-31 vendor HALs stay untouched
            if [ ! -f "$BT_LIB_DIR/libbase.so" ]; then
                echo "ERROR: Missing dependency $BT_LIB_DIR/libbase.so" >&2
                exit 1
            fi
            python3 -c "import sys; d=open(sys.argv[1],'rb').read(); assert b'libbase.so\x00' in d; open(sys.argv[2],'wb').write(d.replace(b'libbase.so\x00', b'libbs34.so\x00'))" "$BT_LIB_DIR/$dep" /tmp/server_configurable_flags_patched.so
            adb push /tmp/server_configurable_flags_patched.so "/tmp/vendor_patch/lib/$dep"
            adb push "$BT_LIB_DIR/libbase.so" "/tmp/vendor_patch/lib/libbs34.so"
            rm -f /tmp/server_configurable_flags_patched.so
        else
            adb push "$BT_LIB_DIR/$dep" "/tmp/vendor_patch/lib/$dep"
        fi
    done
    HAS_BT=1
else
    echo "[2/3] Skipping Bluetooth audio HAL (pass path to built vendor/lib dir to include it)."
fi

echo "[3/3] Applying surgical patches to /vendor in TWRP..."
adb shell "
set -e
mkdir -p /tmp/ven
umount /tmp/ven 2>/dev/null || true
blockdev --setrw /dev/block/mapper/vendor 2>/dev/null || true
mount -o rw /dev/block/mapper/vendor /tmp/ven

# 1. Incoming SMS: patched libsec-ril.so
cp /tmp/vendor_patch/lib64/libsec-ril.so /tmp/ven/lib64/libsec-ril.so
chmod 0644 /tmp/ven/lib64/libsec-ril.so
chcon u:object_r:vendor_file:s0 /tmp/ven/lib64/libsec-ril.so

# 2. Bluetooth A2DP audio HAL (optional if dir was passed)
if [ \"$HAS_BT\" = \"1\" ]; then
    [ -f /tmp/ven/lib/hw/audio.bluetooth.default.so.bak ] || cp /tmp/ven/lib/hw/audio.bluetooth.default.so /tmp/ven/lib/hw/audio.bluetooth.default.so.bak
    cp /tmp/vendor_patch/hw/audio.bluetooth.default.so /tmp/ven/lib/hw/audio.bluetooth.default.so
    chmod 0644 /tmp/ven/lib/hw/audio.bluetooth.default.so
    chcon u:object_r:vendor_file:s0 /tmp/ven/lib/hw/audio.bluetooth.default.so
    for f in /tmp/vendor_patch/lib/*.so; do
        base=\$(basename \"\$f\")
        cp \"\$f\" \"/tmp/ven/lib/\$base\"
        chmod 0644 \"/tmp/ven/lib/\$base\"
        chcon u:object_r:vendor_file:s0 \"/tmp/ven/lib/\$base\"
    done
fi

# 3. Keep TWRP from being overwritten on boot
for f in /tmp/ven/bin/install-recovery.sh /tmp/ven/recovery-from-boot.p /tmp/ven/etc/init/vendor_flash_recovery.rc; do
    [ -e \"\$f\" ] && rm -f \"\$f\" && echo \"Removed \$f\"
done

sync
umount /tmp/ven
rm -rf /tmp/vendor_patch
echo 'VENDOR_PATCH_COMPLETE'
"
