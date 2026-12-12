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
BASE="${BASE:-$HERE}"                         # repo ini sendiri sekarang menjadi root base (berisi build/)

if [ ! -d "$HERE/build" ]; then
    mkdir -p "$HERE/build"
    echo "Cloning VoxCPM (docker-rocm)..." >&2
    git clone -b docker-rocm https://github.com/OpenBMB/VoxCPM.git "$HERE/build" || git clone https://github.com/OpenBMB/VoxCPM.git "$HERE/build"
fi

UPSTREAM_BUILD="$HERE/build/docker/rocm/build.sh"
if [ ! -f "$UPSTREAM_BUILD" ]; then
    echo "Error: Direktori build upstream ($HERE/build) tidak valid." >&2
    exit 1
fi

export REGISTRY="${REGISTRY:-ghcr.io/varkir}"
export IMAGE_NAME="${IMAGE_NAME:-voxcpm}" TAG="${TAG:-rocm}"
export SOURCE_URL="${SOURCE_URL:-https://github.com/varkir/voxcpm-rocm}"
export PUSH="${PUSH:-1}" SHA_TAG="${SHA_TAG:-0}" LOCAL_TAG="${LOCAL_TAG:-0}"

exec "$UPSTREAM_BUILD" "$@"
