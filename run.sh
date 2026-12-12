#!/usr/bin/env bash
set -euo pipefail

HERE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
BASE="${BASE:-$HERE}"

VOXCPM_REPO="${VOXCPM_REPO:-https://github.com/varkir/VoxCPM.git}"
VOXCPM_BRANCH="${VOXCPM_BRANCH:-docker-rocm}"
UPSTREAM_RUN="$HERE/build/docker/rocm/run.sh"

if [ ! -f "$UPSTREAM_RUN" ]; then
  echo "Info: Mengunduh repository VoxCPM ($VOXCPM_REPO, branch $VOXCPM_BRANCH)..." >&2
  rm -rf "$HERE/build"
  git clone --depth 1 -b "$VOXCPM_BRANCH" "$VOXCPM_REPO" "$HERE/build"
fi

if [ ! -f "$UPSTREAM_RUN" ]; then
  echo "Error: Gagal mendapatkan skrip run upstream di $UPSTREAM_RUN" >&2
  exit 1
fi

mkdir -p "$BASE/models" "$BASE/data/voices" "$BASE/lora" "$BASE/output"

# Auto-detect AMD GPU GFX version if not already set (e.g. RX 6700 XT = 100301 -> 10.3.0)
if [ -z "${HSA_OVERRIDE_GFX_VERSION:-}" ]; then
  for prop in /sys/class/kfd/kfd/topology/nodes/*/properties; do
    [ -r "$prop" ] || continue
    gfx="$(awk '/^gfx_target_version / {print $2}' "$prop" 2>/dev/null || true)"
    case "$gfx" in
      100301|100302|100304|100305)
        export HSA_OVERRIDE_GFX_VERSION="10.3.0"
        break
        ;;
      110001|110002)
        export HSA_OVERRIDE_GFX_VERSION="11.0.0"
        break
        ;;
    esac
  done
fi

export DATA_ROOT="${DATA_ROOT:-$BASE}"
export IMAGE="${IMAGE:-ghcr.io/varkir/voxcpm:rocm}"
export NETWORK="${NETWORK-}"
export IP="${IP-}"
export PORT="${PORT:-7770}"
export GRADIO_SERVER_PORT="${GRADIO_SERVER_PORT:-$PORT}"

# Optimal defaults for AMD Radeon RX 6700 XT (RDNA2, 12 GB VRAM)
export VOXCPM_DTYPE="${VOXCPM_DTYPE:-float16}"
export VOXCPM_OPTIMIZE="${VOXCPM_OPTIMIZE:-0}"
export MIOPEN_FIND_MODE="${MIOPEN_FIND_MODE:-FAST}"
export AUTO_SPLIT_WORDS="${AUTO_SPLIT_WORDS:-150}"
export DIT_STEPS="${DIT_STEPS:-10}"

# Indonesian defaults (override with TEXT_NUMBER_LANG= ASR_LANGUAGE= for other languages)
export TEXT_NUMBER_LANG="${TEXT_NUMBER_LANG-id}"
export ASR_LANGUAGE="${ASR_LANGUAGE-id}"

exec "$UPSTREAM_RUN" "$@"
