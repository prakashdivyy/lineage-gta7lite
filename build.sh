#!/usr/bin/env bash
set -euo pipefail

# One-command LineageOS 21 build script for Samsung Galaxy Tab A7 Lite (SM-T225 / gta7lite)
# Auto-tunes JOBS & Java heap on low-RAM machines (<= 12 GB RAM, e.g. 8 GB + 40 GB swap).

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LINEAGE_DIR="${LINEAGE_DIR:-$HOME/lineage-21}"

# Detect total RAM in GB
TOTAL_RAM_GB="$(awk '/MemTotal/ {printf "%d", $2/1024/1024}' /proc/meminfo 2>/dev/null || echo 16)"

# Sync uses more threads (network-bound); compile jobs auto-cap on low-RAM hosts
SYNC_JOBS="${SYNC_JOBS:-8}"
if [ -z "${JOBS:-}" ]; then
    if [ "$TOTAL_RAM_GB" -le 12 ]; then
        JOBS=2
    elif [ "$TOTAL_RAM_GB" -le 20 ]; then
        JOBS=4
    else
        JOBS="$(nproc)"
    fi
fi

if [ -z "${_JAVA_OPTIONS:-}" ] && [ "$TOTAL_RAM_GB" -le 12 ]; then
    export _JAVA_OPTIONS="-Xmx4g"
fi

# Ensure git identity is configured (required by repo init inside fresh Docker containers)
git config --global user.name >/dev/null 2>&1 || git config --global user.name "gta7lite Builder"
git config --global user.email >/dev/null 2>&1 || git config --global user.email "builder@gta7lite.local"
git config --global color.ui true

echo "=== LineageOS 21 Builder for SM-T225 (gta7lite) ==="
echo "Repo root:    $REPO_ROOT"
echo "Lineage dir:  $LINEAGE_DIR"
echo "Detected RAM: ${TOTAL_RAM_GB} GB"
echo "Sync jobs:    $SYNC_JOBS"
echo "Compile jobs: $JOBS"
echo "Java options: ${_JAVA_OPTIONS:-default}"

mkdir -p "$LINEAGE_DIR"
cd "$LINEAGE_DIR"

# 1. Initialize and sync LineageOS 21.0 (shallow clone saves disk & bandwidth)
if [ ! -d ".repo" ]; then
    repo init -u https://github.com/LineageOS/android.git -b lineage-21.0 --git-lfs --depth=1
fi

mkdir -p .repo/local_manifests
cp "$REPO_ROOT/local_manifests/gta7lite.xml" .repo/local_manifests/

if [ "${SKIP_SYNC:-0}" != "1" ]; then
    repo sync -c --no-clone-bundle --no-tags --optimized-fetch --prune -j"$SYNC_JOBS"
fi

# 2. Copy device tree, prebuilt kernel, and vendor blobs (Soong/find do not follow symlinks outside /src)
mkdir -p device/samsung vendor/samsung
for d in device/samsung/gta7lite device/samsung/gta7lite-kernel vendor/samsung/gta7lite; do
    [ -L "$d" ] && rm -f "$d"
done
rsync -a --delete "$REPO_ROOT/device/samsung/gta7lite/" device/samsung/gta7lite/
rsync -a --delete "$REPO_ROOT/device/samsung/gta7lite-kernel/" device/samsung/gta7lite-kernel/
rsync -a --delete "$REPO_ROOT/vendor/samsung/gta7lite/" vendor/samsung/gta7lite/

# 3. Apply Samsung IMS Sem* framework shims & outgoing SMS fix
python3 "$REPO_ROOT/patches/frameworks_base/apply_ims_patches.py" "$LINEAGE_DIR"
python3 "$REPO_ROOT/patches/frameworks_opt_telephony/apply_sms_patches.py" "$LINEAGE_DIR"

# 3b. Remove duplicate iso9660/udf genfscon rules that clash with stock Samsung vendor_sepolicy.cil
LINEAGE_GENFS="$LINEAGE_DIR/device/lineage/sepolicy/common/private/genfs_contexts"
if [ -f "$LINEAGE_GENFS" ]; then
    sed -i '/^genfscon iso9660 /d; /^genfscon udf /d' "$LINEAGE_GENFS"
fi

# 4. Build LineageOS 21 for gta7lite
export USE_CCACHE=1
export CCACHE_EXEC=/usr/bin/ccache
export CCACHE_DIR="$LINEAGE_DIR/.ccache"
export CCACHE_COMPRESS=1
mkdir -p "$CCACHE_DIR"
ccache -M 50G || true

# AOSP build/envsetup.sh references unset variables (e.g. $TOP), so disable set -u
set +u
source build/envsetup.sh

# Auto-detect the active release config (e.g. ap2a, ap1a) for Android 14 QPR2+
RELEASE="${TARGET_RELEASE:-}"
if [ -z "$RELEASE" ]; then
    for cand in ap2a ap1a trunk_staging; do
        if [ -f "build/release/build_config/${cand}.scl" ] || \
           [ -f "build/release/release_configs/${cand}.textproto" ] || \
           [ -f "vendor/lineage/release/release_configs/${cand}.textproto" ]; then
            RELEASE="$cand"
            break
        fi
    done
fi
if [ -z "$RELEASE" ]; then
    # Fallback: grab the first release config file present
    first_rc="$(ls build/release/build_config/*.scl build/release/release_configs/*.textproto 2>/dev/null | head -n 1 || true)"
    RELEASE="$(basename "${first_rc%.*}")"
fi

BUILD_VARIANT="${BUILD_VARIANT:-user}"
BUILD_TARGET="${BUILD_TARGET:-systemimage systemextimage productimage audio.bluetooth.default}"

# Prevent stale /system_ext symlink loops from earlier incremental builds
OUT_DIR="$LINEAGE_DIR/out/target/product/gta7lite"
[ -L "$OUT_DIR/root/system_ext" ] && rm -f "$OUT_DIR/root/system_ext"
if [ -d "$OUT_DIR/system/system_ext" ] && [ ! -L "$OUT_DIR/system/system_ext" ]; then
    rm -rf "$OUT_DIR/system/system_ext"
fi

echo "Using lunch combo: lineage_gta7lite-${RELEASE}-${BUILD_VARIANT}"
echo "Build target(s):   ${BUILD_TARGET}"
lunch "lineage_gta7lite-${RELEASE}-${BUILD_VARIANT}"
# shellcheck disable=SC2086
mka ${BUILD_TARGET} -j"$JOBS"

echo "=== Build Complete ==="
ls -lh "$OUT_DIR/system.img" "$OUT_DIR/system_ext.img" "$OUT_DIR/product.img" "$OUT_DIR/vendor/lib/hw/audio.bluetooth.default.so" "$OUT_DIR/"*.zip 2>/dev/null || true
