#!/usr/bin/env bash
# Jalankan VoxCPM WebUI dengan pengaturan server ini (RX 6700 XT, network varkir).
#
#   ./run.sh                          -> WebUI di http://10.20.0.11:4000 / http://<ip-server>:4000
#   ./run.sh python lora_ft_webui.py  -> UI training LoRA
#
# Semua nilai di bawah bisa ditimpa dari luar, misalnya:
#   NETWORK= IP= PORT=8808 ./run.sh   (tanpa network khusus, port 8808)
set -euo pipefail

HERE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
BASE="${BASE:-$HERE}"                         # repo ini sendiri sekarang menjadi root base (berisi build/ models/ data/ ...)

if [ ! -d "$HERE/build" ]; then
    mkdir -p "$HERE/build"
    echo "Cloning VoxCPM (docker-rocm)..." >&2
    git clone -b docker-rocm https://github.com/OpenBMB/VoxCPM.git "$HERE/build" || git clone https://github.com/OpenBMB/VoxCPM.git "$HERE/build"
fi

UPSTREAM_RUN="$HERE/build/docker/rocm/run.sh"
if [ ! -f "$UPSTREAM_RUN" ]; then
    echo "Error: Direktori build upstream ($HERE/build) tidak valid." >&2
    exit 1
fi

export DATA_ROOT="${DATA_ROOT:-$HERE}"
export IMAGE="${IMAGE:-ghcr.io/varkir/voxcpm:rocm}"
export NETWORK="${NETWORK-varkir}" IP="${IP-10.20.0.11}" PORT="${PORT:-4000}"
export TEXT_NUMBER_LANG="${TEXT_NUMBER_LANG-id}"
export ASR_LANGUAGE="${ASR_LANGUAGE-id}"

exec "$UPSTREAM_RUN" "$@"
