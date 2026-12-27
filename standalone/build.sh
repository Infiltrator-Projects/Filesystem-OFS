#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Compile and inspect the production freestanding OFS module only.
set -euo pipefail
export LC_ALL=C
root=$(cd "$(dirname "$0")/.." && pwd -P)
profile=portable
output="$root/build/OFS.so"
inspect_only=0
while (($#)); do
  case $1 in
    --profile) profile=$2; shift 2;;
    --output) output=$2; shift 2;;
    --inspect-only) inspect_only=1; shift;;
    *) echo "Unknown OFS build option: $1" >&2; exit 2;;
  esac
done
case "$profile" in portable|aggressive);; *) exit 2;; esac
inspect() {
  local so=$1
  [[ -f "$so" && ! -L "$so" && "$(basename "$so")" == OFS.so ]]
  readelf -h "$so" | grep -F 'DYN (Shared object file)' >/dev/null
  readelf -h "$so" | grep -F 'Advanced Micro Devices X86-64' >/dev/null
  [[ "$(nm -D --defined-only "$so" | awk '{print $NF}' | sort -u)" == infiltrator_filesystem_api_v2 ]]
  [[ -z "$(nm -D --undefined-only "$so")" ]]
  if readelf -d "$so" | grep -E '\((NEEDED|INIT|INIT_ARRAY|FINI|FINI_ARRAY|TEXTREL)\)'; then exit 1; fi
  readelf -Wr "$so" | awk '/R_X86_64_/ && !/R_X86_64_RELATIVE/ {bad=1; print} END {exit bad}'
  readelf -p .ifsmeta "$so" | grep -F 'IFS-MODULE:ofs:common2' >/dev/null
  if readelf -p .ifsmeta "$so" | grep -F 'IFS-MODULE:ofs:3'; then exit 1; fi
}
output=$(realpath -m "$output")
if ((inspect_only)); then inspect "$output"; exit 0; fi
[[ ! -L /Temporary ]]
# A compiler should never request administrative access to create scratch space.
scratch=/Temporary
if [[ ! -d "$scratch" || ! -w "$scratch" ]]; then scratch=${TMPDIR:-/tmp}; fi
[[ "$scratch" == /* && -d "$scratch" && -w "$scratch" ]]
work=$(mktemp -d -- "$scratch/ofs.XXXXXXXX")
export TMPDIR="$work" TMP="$work" TEMP="$work"
trap 'rm -rf -- "$work"' EXIT
bash "$root/standalone/prepare-common.sh"
base="$root/native/filesystems/ofs"
flags=(-std=c11 -Wall -Wextra -Werror -fPIC -mno-red-zone -fno-stack-protector -fno-builtin -fno-tree-loop-distribute-patterns -ffreestanding -fvisibility=hidden)
if [[ "$profile" == aggressive ]]; then
  flags+=(-O3 -march=native -mtune=native -flto=auto -mno-avx -mno-avx2 -mno-avx512f -mno-amx-tile)
else
  flags+=(-O2 -march=x86-64 -mtune=generic)
fi
cc=$(command -v "${CC:-cc}")
"$cc" "${flags[@]}" -I"$base/module" -I"$base/core" -I"$base/efi" -I"$root/src/infiltratr-common/include" -I"$root/native/include" \
  -mgeneral-regs-only -fcf-protection=none -nostdlib -shared -Wl,-z,nopack-relative-relocs,-z,noexecstack,-z,max-page-size=4096 -Wl,-Bsymbolic -Wl,-z,defs -Wl,-z,relro -Wl,-z,now -Wl,-z,noexecstack \
  -o "$work/OFS.so" "$base/module/ofs_common.c" "$base/module/ofs_memory.c" \
  "$base/core/ofs_core.c" "$base/core/ofs_primitives.c" "$base/core/ofs_volume.c" "$base/core/ofs_nodes.c" \
  "$base/core/ofs_files.c" "$base/core/ofs_namespace.c" "$base/core/ofs_check.c" "$base/core/ofs_strings.c" "$base/core/ofs_cache.c"
inspect "$work/OFS.so"
mkdir -p "$(dirname "$output")"
install -m 0644 "$work/OFS.so" "$output"
cmp "$work/OFS.so" "$output"
printf 'BUILT OFS.so %s %s\n' "$profile" "${flags[*]}"
