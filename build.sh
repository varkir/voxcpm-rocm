#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
BASE="${BASE:-$HERE}"

UPSTREAM_BUILD="$HERE/build/docker/rocm/build.sh"
if [ ! -f "$UPSTREAM_BUILD" ]; then
    echo "Info: Mengunduh repository VoxCPM (branch docker-rocm)..." >&2
    rm -rf "$HERE/build"
    git clone -b docker-rocm https://github.com/OpenBMB/VoxCPM.git "$HERE/build"
fi

if [ ! -f "$UPSTREAM_BUILD" ]; then
    echo "Error: Gagal mendapatkan skrip build upstream di $UPSTREAM_BUILD" >&2
    exit 1
fi

mkdir -p "$BASE/models" "$BASE/data" "$BASE/lora" "$BASE/output"
export REGISTRY="${REGISTRY:-ghcr.io/varkir}"
export IMAGE_NAME="${IMAGE_NAME:-voxcpm}" TAG="${TAG:-rocm}"
export SOURCE_URL="${SOURCE_URL:-https://github.com/varkir/voxcpm-rocm}"
export PUSH="${PUSH:-1}" SHA_TAG="${SHA_TAG:-0}" LOCAL_TAG="${LOCAL_TAG:-0}"

exec "$UPSTREAM_BUILD" "$@"
