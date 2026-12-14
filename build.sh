#!/usr/bin/env bash
set -euo pipefail

# One-command LineageOS 21 build script for Samsung Galaxy Tab A7 Lite (SM-T225 / gta7lite)
# Run on a Linux x86_64 host (recommended: 16+ vCPU, 32+ GB RAM, 350+ GB disk)

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LINEAGE_DIR="${LINEAGE_DIR:-$HOME/lineage-21}"
JOBS="${JOBS:-$(nproc)}"

echo "=== LineageOS 21 Builder for SM-T225 (gta7lite) ==="
echo "Repo root:   $REPO_ROOT"
echo "Lineage dir: $LINEAGE_DIR"
echo "CPU jobs:    $JOBS"

mkdir -p "$LINEAGE_DIR"
cd "$LINEAGE_DIR"

# 1. Initialize and sync LineageOS 21.0 (shallow clone saves disk & bandwidth)
if [ ! -d ".repo" ]; then
    repo init -u https://github.com/LineageOS/android.git -b lineage-21.0 --git-lfs --depth=1
fi

mkdir -p .repo/local_manifests
cp "$REPO_ROOT/local_manifests/gta7lite.xml" .repo/local_manifests/

repo sync -c --no-clone-bundle --no-tags --optimized-fetch --prune -j"$JOBS"

# 2. Link device tree, prebuilt kernel, and vendor blobs from this repository
mkdir -p device/samsung vendor/samsung
rm -rf device/samsung/gta7lite device/samsung/gta7lite-kernel vendor/samsung/gta7lite
ln -sfn "$REPO_ROOT/device/samsung/gta7lite" device/samsung/gta7lite
ln -sfn "$REPO_ROOT/device/samsung/gta7lite-kernel" device/samsung/gta7lite-kernel
ln -sfn "$REPO_ROOT/vendor/samsung/gta7lite" vendor/samsung/gta7lite

# 3. Apply Samsung IMS Sem* framework shims
python3 "$REPO_ROOT/patches/frameworks_base/apply_ims_patches.py" "$LINEAGE_DIR"

# 4. Build LineageOS 21 for gta7lite
export USE_CCACHE=1
export CCACHE_EXEC=/usr/bin/ccache
ccache -M 50G || true

source build/envsetup.sh
lunch lineage_gta7lite-userdebug
mka bacon -j"$JOBS"

echo "=== Build Complete ==="
ls -lh "$LINEAGE_DIR/out/target/product/gta7lite/"*.zip "$LINEAGE_DIR/out/target/product/gta7lite/system.img" 2>/dev/null || true
