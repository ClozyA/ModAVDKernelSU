#!/usr/bin/env bash
# Host-side driver (CI and local): resolve a target and build kernelsu.ko inside the DDK container.
# Usage: tools/ksu-lkm/build-target.sh <target-id> <ksu-repo-dir> <work-dir>
set -euo pipefail

TARGET=$1
[[ "$TARGET" =~ ^[a-z0-9][a-z0-9._-]*$ ]] || { echo "Invalid target ID" >&2; exit 1; }
KSU_REPO=$(cd "$2" && pwd)
WORK=$(mkdir -p "$3" && cd "$3" && pwd)
ROOT=$(cd "$(dirname "$0")" && pwd)

TDIR=$WORK/$TARGET
mkdir -p "$TDIR"
python3 -I "$ROOT/fetch_kernel_source.py" --target "$TARGET" --out "$TDIR"

# shellcheck disable=SC1090,SC1091
source <(tr -d '\r' < "$TDIR/target.env")
read -r -a PATCH_LIST <<< "$PATCHES"

echo "== Building $TARGET @ $KSU_COMMIT in $DDK_IMAGE (patches: ${PATCH_LIST[*]:-none})"
docker run --rm --platform linux/amd64 --network none \
  -e KERNEL_RELEASE="$KERNEL_RELEASE" \
  -e KSU_COMMIT_COUNT="$KSU_COMMIT_COUNT" \
  -v "$TDIR:/in" \
  -v "$KSU_REPO:/ksu:ro" \
  -v "$ROOT/patches:/patches:ro" \
  -v "$ROOT/build-lkm.sh:/build-lkm.sh:ro" \
  "$DDK_IMAGE" bash /build-lkm.sh "$SRC_TGZ" "$KSU_COMMIT" "out" ${PATCH_LIST[@]+"${PATCH_LIST[@]}"}

actual=$(sha256sum "$TDIR/out/kernelsu.ko")
actual=${actual%% *}
actual_size=$(stat -c %s "$TDIR/out/kernelsu.ko")
echo "LKM size: $actual_size bytes"
echo "LKM SHA-256: $actual"
if [[ -n "$LKM_SIZE" && "$actual_size" != "$LKM_SIZE" ]]; then
  echo "Expected LKM size: $LKM_SIZE bytes" >&2
  exit 1
fi
if [[ -n "$LKM_SHA256" && "$actual" != "$LKM_SHA256" ]]; then
  echo "Expected LKM SHA-256: $LKM_SHA256" >&2
  exit 1
fi
