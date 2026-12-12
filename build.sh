#!/usr/bin/env bash
# Build image VoxCPM ROCm lalu upload ke GitHub Packages.
#
#   ./build.sh             -> build + push ghcr.io/varkir/voxcpm:rocm
#   PUSH=0 ./build.sh      -> build saja, tanpa upload
#   ./build.sh --no-cache  -> argumen tambahan diteruskan ke "podman build"
#
# Upload butuh login sekali: podman login ghcr.io  (token dengan izin write:packages)
set -euo pipefail

HERE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
BASE="${BASE:-$(dirname "$HERE")}"          # folder induk: berisi build/ (repo VoxCPM)

UPSTREAM_REPO="${UPSTREAM_REPO:-https://github.com/OpenBMB/VoxCPM.git}"
UPSTREAM_BRANCH="${UPSTREAM_BRANCH:-docker-rocm}"

UPSTREAM_BUILD="$BASE/build/docker/rocm/build.sh"
if [ ! -f "$UPSTREAM_BUILD" ]; then
    echo "Info: Script build upstream tidak ditemukan, melakukan git clone..."
    git clone -b "$UPSTREAM_BRANCH" "$UPSTREAM_REPO" "$BASE/build" || git clone "$UPSTREAM_REPO" "$BASE/build"
fi

export REGISTRY="${REGISTRY:-ghcr.io/varkir}"
export IMAGE_NAME="${IMAGE_NAME:-voxcpm}" TAG="${TAG:-rocm}"
export SOURCE_URL="${SOURCE_URL:-https://github.com/varkir/voxcpm-rocm}"
export PUSH="${PUSH:-1}" SHA_TAG="${SHA_TAG:-0}" LOCAL_TAG="${LOCAL_TAG:-0}"

exec "$UPSTREAM_BUILD" "$@"
