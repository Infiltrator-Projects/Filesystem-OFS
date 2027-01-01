#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Qualify the installed OFS SO and PDF without Python.
set -euo pipefail
usage() { echo 'usage: check-package.sh PACKAGE --profile portable|aggressive' >&2; exit 2; }
(($# >= 3)) || usage
package=$(realpath -- "$1"); shift
profile=
while (($#)); do
  case "$1" in
    --profile) (($# >= 2)) || usage; profile=$2; shift 2 ;;
    *) usage ;;
  esac
done
[[ "$profile" == portable || "$profile" == aggressive ]] || usage
root=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
repo=Filesystem-OFS
module=OFS.so
abi=infiltrator_filesystem_api_v2
if [[ -f "$root/SOURCE-REVISION" ]]; then
  revision=$(tr -d '\r\n' < "$root/SOURCE-REVISION")
else
  revision=$(git -C "$root" rev-parse HEAD)
fi
[[ "$revision" =~ ^[0-9a-f]{40}$ ]] || { echo 'Invalid source revision' >&2; exit 1; }
[[ "$(dpkg-deb -f "$package" Package)" == "${repo,,}" &&
   "$(dpkg-deb -f "$package" Architecture)" == amd64 &&
   "$(dpkg-deb -f "$package" X-Infiltrator-PGO)" == disabled &&
   "$(dpkg-deb -f "$package" X-Infiltrator-Native-Profile)" == "$profile" &&
   "$(dpkg-deb -f "$package" X-Infiltrator-Source-Revision)" == "$revision" ]] || {
  echo 'Debian package identity, profile or source revision mismatch' >&2; exit 1;
}
if [ ! -d /Temporary ]; then
  if [ "$(id -u)" -eq 0 ]; then install -d -m 1777 /Temporary; else sudo install -d -m 1777 /Temporary; fi
fi
[ -d /Temporary ] && [ ! -L /Temporary ] && [ -w /Temporary ] || { echo "Invalid /Temporary workspace" >&2; exit 1; }
work=$(mktemp -d /Temporary/ofs.XXXXXXXX)
export TMPDIR="$work" TMP="$work" TEMP="$work"
trap 'rm -rf -- "$work"' EXIT
dpkg-deb -x "$package" "$work"
so="$work/System/Libraries/Filesystems/OFS.so"
pdf="$work/System/Resources/Manuals/Filesystems/OFS.pdf"
[[ -f "$so" && ! -L "$so" && -f "$pdf" && ! -L "$pdf" &&
   "$(head -c 5 "$pdf")" == '%PDF-' ]] || {
  echo 'Missing valid regular filesystem SO or PDF' >&2; exit 1;
}
readelf -h "$so" | grep -F 'DYN (Shared object file)' >/dev/null || {
  echo 'Filesystem SO must be ELF DYN' >&2; exit 1;
}
readelf -h "$so" | grep -F 'Advanced Micro Devices X86-64' >/dev/null || {
  echo 'Filesystem SO must be ELF x86-64' >&2; exit 1;
}
nm -D --defined-only "$so" | awk -v symbol="$abi" '$NF == symbol { found=1 } END { exit !found }' || {
  echo "Required native Common ABI missing: $abi" >&2; exit 1;
}
while IFS= read -r needed; do
  [[ -n "$needed" ]] || continue
  case "$needed" in
    libc.so.6|libpthread.so.0|libm.so.6|ld-linux-x86-64.so.2|libcrypto.so.3|libsqlite3.so.0|libstdc++.so.6|libgcc_s.so.1) ;;
    *) echo "Unexpected filesystem runtime dependency: $needed" >&2; exit 1 ;;
  esac
done < <(readelf -d "$so" | sed -nE 's/.*\(NEEDED\).*Shared library: \[([^]]+)\].*/\1/p')
[[ "$(dpkg-deb -f "$package" X-Infiltrator-Resource-SHA256)" == "$(sha256sum "$so" | cut -d' ' -f1)" &&
   "$(dpkg-deb -f "$package" X-Infiltrator-PDF-SHA256)" == "$(sha256sum "$pdf" | cut -d' ' -f1)" ]] || {
  echo 'Package SO or manual checksum mismatch' >&2; exit 1;
}
expected=("System/Libraries/Filesystems/OFS.so" "System/Resources/Manuals/Filesystems/OFS.pdf")
mapfile -t actual < <(find "$work" \( -type f -o -type l \) -printf '%P\n' | LC_ALL=C sort)
mapfile -t known < <(printf '%s\n' "${expected[@]}" | LC_ALL=C sort)
[[ "${actual[*]}" == "${known[*]}" ]] || {
  echo 'Unexpected or missing filesystem package payload' >&2; exit 1;
}
bash "$root/standalone/build.sh" --inspect-only --output "$so"
bash "$(dirname "$0")/../tests/check-single-driver.sh" "$so"
if [[ "$profile" == aggressive ]]; then
  [[ "$(dpkg-deb -f "$package" X-Infiltrator-Cflags)" == *"-O3 -march=native -mtune=native -flto=auto"* ]]
  [[ "$(dpkg-deb -f "$package" X-Infiltrator-LTO)" == enabled ]]
fi
echo "FILESYSTEM-PACKAGE-CONTENTS-PASS $repo $profile"
