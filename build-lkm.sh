#!/usr/bin/env bash
# Build kernelsu.ko against the exact kernel/common source of a ModAVD AVD kernel.
# Runs inside the pinned DDK container so Clang matches GKI codegen.
#
# Mounts: /in      = output dir from fetch_kernel_source.py (kernel-ranchu, common-<sha>.tar.gz)
#         /ksu     = tiann/KernelSU git checkout (read-only)
#         /patches = tools/ksu-lkm/patches (read-only)
# Usage:  build-lkm.sh <src.tgz> <ksu-commit> <out-dir-under-/in> [patch-name ...]
set -euo pipefail

SRC_TGZ=/in/$1
KSU_COMMIT=$2
OUT=/in/$3
shift 3
PATCHES=("$@")

unset CROSS_COMPILE
export ARCH=x86_64 LLVM=1 LLVM_IAS=1 LC_ALL=C
export KBUILD_BUILD_USER=modavd KBUILD_BUILD_HOST=modavd KBUILD_BUILD_TIMESTAMP="@0"
W=/work
KSRC=$W/common
KDIR=$W/kdir
mkdir -p "$KSRC" "$KDIR" "$OUT"

echo "== extract kernel source"
tar xzf "$SRC_TGZ" -C "$KSRC"
cd "$KSRC"

echo "== extract kernel config from kernel-ranchu (CONFIG_IKCONFIG=y)"
CONFIG=$OUT/device.config
sh scripts/extract-ikconfig /in/kernel-ranchu > "$CONFIG"
grep -q '^CONFIG_X86_64=y' "$CONFIG" || { echo "config extraction failed" >&2; exit 1; }
if grep -qx 'CONFIG_MODULE_FORCE_UNLOAD=y' "$CONFIG"; then
  echo "Target kernel allows forced module unload" >&2
  exit 1
fi

# Out-of-tree LKM build without full Module.symvers (matches upstream ddk-lkm workflows).
sed -i -E 's/^([[:space:]]*)check_exports\(mod\);/\1\/\/ check_exports(mod);/' scripts/mod/modpost.c
sed -i -E 's/^([[:space:]]*)s->module = exp->module;/\1\/\/ s->module = exp->module;/' scripts/mod/modpost.c
sed -i 's/^static void check_exports(/static void __attribute__((unused)) check_exports(/' scripts/mod/modpost.c
sed -i 's/__version_ext_names\\") =\\n/__version_ext_names\\") = \\"\\"\\n/' scripts/mod/modpost.c

echo "== olddefconfig"
cp "$CONFIG" "$KDIR/.config"
make O="$KDIR" KERNELRELEASE="$KERNEL_RELEASE" olddefconfig >/dev/null
DRIFT=$(diff <(grep -E '^CONFIG_' "$CONFIG" | sort) <(grep -E '^CONFIG_' "$KDIR/.config" | sort) \
  | grep -E '^[<>]' \
  | grep -vE 'CONFIG_(CC_VERSION_TEXT|CLANG_VERSION|LLD_VERSION|AS_VERSION|PAHOLE_VERSION|RUSTC_VERSION_TEXT|BINDGEN_VERSION_TEXT|RUSTC_VERSION|RUSTC_LLVM_VERSION|GCC_ASM_GOTO_OUTPUT_WORKAROUND)=' || true)
if [ -n "$DRIFT" ]; then
  echo "!! config drift vs device:" >&2
  echo "$DRIFT" | head -40 >&2
  exit 1
fi

echo "== modules_prepare"
make O="$KDIR" KERNELRELEASE="$KERNEL_RELEASE" -j"$(nproc)" modules_prepare > "$OUT/modules_prepare.log" 2>&1 \
  || { grep -nE 'rror|\*\*\*' "$OUT/modules_prepare.log" | head -20 >&2; exit 1; }
make O="$KDIR" KERNELRELEASE="$KERNEL_RELEASE" -j"$(nproc)" security/selinux/built-in.a >/dev/null

echo "== KernelSU source @ $KSU_COMMIT"
git config --global --add safe.directory /ksu
KSU_SHA=$(git -C /ksu rev-parse --verify "$KSU_COMMIT^{commit}")
test "$KSU_SHA" = "$KSU_COMMIT"
if [[ "$(git -C /ksu rev-parse --is-shallow-repository)" != false ||
      "$(git -C /ksu rev-list --count "$KSU_SHA")" != "$KSU_COMMIT_COUNT" ]]; then
  echo "A full locked KernelSU history is required (expected $KSU_COMMIT_COUNT commits)" >&2
  exit 1
fi
git clone -q --shared --no-checkout /ksu "$W/KernelSU"
cd "$W/KernelSU"
git checkout -q --detach "$KSU_SHA"
echo "   $(git describe --tags --always) ($KSU_SHA), $(git rev-list --count HEAD) commits"

for p in ${PATCHES[@]+"${PATCHES[@]}"}; do
  if git apply --check "/patches/$p" 2>/dev/null; then
    echo "== apply $p"
    git apply -v "/patches/$p"
  elif git apply --reverse --check "/patches/$p" 2>/dev/null; then
    echo "== skip $p (already present in $KSU_COMMIT)"
  else
    echo "!! $p applies neither forward nor in reverse to $KSU_COMMIT" >&2
    git apply -v "/patches/$p"
    exit 1
  fi
done

cd kernel
make -C "$KDIR" KERNELRELEASE="$KERNEL_RELEASE" M="$PWD" src="$PWD" -j"$(nproc)" modules \
  CONFIG_KSU=m CONFIG_KSU_X86_PATCH_SYSCALL_DISPATCHER=y > "$OUT/module.log" 2>&1 \
  || { grep -nE 'error' "$OUT/module.log" | head -20 >&2; exit 1; }
grep -E 'version' "$OUT/module.log" | sort -u | head -3 || true

llvm-strip -d kernelsu.ko
llvm-objcopy --dump-section ".modinfo=$OUT/module.modinfo" kernelsu.ko "$W/kernelsu-inspect.ko"
tr '\0' '\n' < "$OUT/module.modinfo" > "$OUT/module-info.txt"
grep -qx 'name=kernelsu' "$OUT/module-info.txt"
VERMAGIC=$(sed -n 's/^vermagic=//p' "$OUT/module-info.txt")
test "${VERMAGIC%% *}" = "$KERNEL_RELEASE" || {
  echo "Unexpected vermagic: $VERMAGIC (expected $KERNEL_RELEASE)" >&2
  exit 1
}
llvm-nm --defined-only kernelsu.ko > "$OUT/module-symbols.txt"
if grep -Eq '[[:space:]]cleanup_module$' "$OUT/module-symbols.txt"; then
  echo "Unexpected unload entry point in KernelSU LKM" >&2
  exit 1
fi
cp kernelsu.ko "$OUT/kernelsu.ko"
echo "vermagic: $VERMAGIC"
