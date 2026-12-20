#!/usr/bin/env bash
set -euo pipefail

# One-click Docker wrapper for Omarchy / Arch / Ubuntu Linux x86_64 hosts.
# Usage: ./run-docker-build.sh

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DATA_DIR="${BUILD_DATA_DIR:-$HOME/lineage-21}"
IMAGE_NAME="los21-builder"

# Warn if low RAM (< 16 GB) and swap < 32 GB
if [ -r /proc/meminfo ]; then
    TOTAL_RAM_GB="$(awk '/MemTotal/ {printf "%d", $2/1024/1024}' /proc/meminfo)"
    TOTAL_SWAP_GB="$(awk '/SwapTotal/ {printf "%d", $2/1024/1024}' /proc/meminfo)"
    if [ "$TOTAL_RAM_GB" -le 12 ] && [ "$TOTAL_SWAP_GB" -lt 32 ]; then
        echo "WARNING: Detected ${TOTAL_RAM_GB} GB RAM and only ${TOTAL_SWAP_GB} GB swap."
        echo "For an 8 GB RAM machine, add a 40 GB swapfile first or the build may OOM:"
        echo "  sudo fallocate -l 40G /swapfile && sudo chmod 600 /swapfile && sudo mkswap /swapfile && sudo swapon /swapfile"
        echo ""
        read -r -p "Continue anyway? [y/N] " ans
        [[ "${ans:-N}" =~ ^[Yy]$ ]] || exit 1
    fi
fi

mkdir -p "$BUILD_DATA_DIR"

echo "=== Building Docker image ($IMAGE_NAME) ==="
docker build -t "$IMAGE_NAME" "$REPO_ROOT/docker"

echo "=== Starting LineageOS 21 build in Docker ==="
docker run -it --rm \
    -v "$REPO_ROOT:/repo" \
    -v "$BUILD_DATA_DIR:/src" \
    -e LINEAGE_DIR=/src \
    -e SYNC_JOBS="${SYNC_JOBS:-8}" \
    -e SKIP_SYNC="${SKIP_SYNC:-0}" \
    ${BUILD_VARIANT:+-e BUILD_VARIANT="$BUILD_VARIANT"} \
    ${BUILD_TARGET:+-e BUILD_TARGET="$BUILD_TARGET"} \
    ${JOBS:+-e JOBS="$JOBS"} \
    ${_JAVA_OPTIONS:+-e _JAVA_OPTIONS="$_JAVA_OPTIONS"} \
    "$IMAGE_NAME" \
    bash -c "/repo/build.sh"
