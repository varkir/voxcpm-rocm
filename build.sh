#!/usr/bin/env bash
set -euo pipefail

HERE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
BASE="${BASE:-$HERE}"

VOXCPM_REPO="${VOXCPM_REPO:-https://github.com/varkir/VoxCPM.git}"
VOXCPM_BRANCH="${VOXCPM_BRANCH:-docker-rocm}"
UPSTREAM_BUILD="$HERE/build/docker/rocm/build.sh"

if [ ! -f "$UPSTREAM_BUILD" ]; then
  echo "Info: Mengunduh repository VoxCPM ($VOXCPM_REPO, branch $VOXCPM_BRANCH)..." >&2
  rm -rf "$HERE/build"
  git clone --depth 1 -b "$VOXCPM_BRANCH" "$VOXCPM_REPO" "$HERE/build"
elif [ "${UPDATE_BUILD:-0}" = "1" ]; then
  echo "Info: Memperbarui repository build/..." >&2
  git -C "$HERE/build" pull --ff-only
fi

if [ ! -f "$UPSTREAM_BUILD" ]; then
  echo "Error: Gagal mendapatkan skrip build upstream di $UPSTREAM_BUILD" >&2
  exit 1
fi

mkdir -p "$BASE/models" "$BASE/data/voices" "$BASE/lora" "$BASE/output"

export REGISTRY="${REGISTRY:-ghcr.io/varkir}"
export IMAGE_NAME="${IMAGE_NAME:-voxcpm}"
export TAG="${TAG:-rocm}"
export SOURCE_URL="${SOURCE_URL:-https://github.com/varkir/voxcpm-rocm}"
export PUSH="${PUSH:-0}"
export SHA_TAG="${SHA_TAG:-0}"
export LOCAL_TAG="${LOCAL_TAG:-0}"

exec "$UPSTREAM_BUILD" "$@"
