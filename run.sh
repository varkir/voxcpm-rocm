#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
BASE="${BASE:-$HERE}"

UPSTREAM_RUN="$HERE/build/docker/rocm/run.sh"
if [ ! -f "$UPSTREAM_RUN" ]; then
    echo "Info: Mengunduh repository VoxCPM (branch docker-rocm)..." >&2
    rm -rf "$HERE/build"
    git clone -b docker-rocm https://github.com/OpenBMB/VoxCPM.git "$HERE/build"
fi

if [ ! -f "$UPSTREAM_RUN" ]; then
    echo "Error: Gagal mendapatkan skrip run upstream di $UPSTREAM_RUN" >&2
    exit 1
fi

mkdir -p "$BASE/models" "$BASE/data" "$BASE/lora" "$BASE/output"
export DATA_ROOT="${DATA_ROOT:-$BASE}"
export IMAGE="${IMAGE:-ghcr.io/varkir/voxcpm:rocm}"
export NETWORK="${NETWORK-varkir}" IP="${IP-10.20.0.11}" PORT="${PORT:-4000}"
export TEXT_NUMBER_LANG="${TEXT_NUMBER_LANG-id}"
export ASR_LANGUAGE="${ASR_LANGUAGE-id}"

exec "$UPSTREAM_RUN" "$@"
