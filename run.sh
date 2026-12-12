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
BASE="${BASE:-$(dirname "$HERE")}"          # folder induk: berisi build/ models/ data/ ...

UPSTREAM_REPO="${UPSTREAM_REPO:-https://github.com/OpenBMB/VoxCPM.git}"
UPSTREAM_BRANCH="${UPSTREAM_BRANCH:-docker-rocm}"

UPSTREAM_RUN="$BASE/build/docker/rocm/run.sh"
if [ ! -f "$UPSTREAM_RUN" ]; then
    echo "Info: Script run upstream tidak ditemukan, melakukan git clone..."
    git clone -b "$UPSTREAM_BRANCH" "$UPSTREAM_REPO" "$BASE/build" || git clone "$UPSTREAM_REPO" "$BASE/build"
fi

export DATA_ROOT="${DATA_ROOT:-$BASE}"
export IMAGE="${IMAGE:-ghcr.io/varkir/voxcpm:rocm}"
export NETWORK="${NETWORK-varkir}" IP="${IP-10.20.0.11}" PORT="${PORT:-4000}"
export TEXT_NUMBER_LANG="${TEXT_NUMBER_LANG-id}"
export ASR_LANGUAGE="${ASR_LANGUAGE-id}"

exec "$UPSTREAM_RUN" "$@"
