#!/usr/bin/env bash
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(dirname "$here")"
out="$here/lib"
mkdir -p "$out"

fpc -O3 -Mobjfpc -Sh ${FPCFLAGS:-} -FU"$out" -FE"$here" \
  -Fu"$root/source" -Fu"$root/pascalutils/source" \
  "$here/libpaspcre2_benchmark.lpr" >"$out/build.log" 2>&1 || {
  cat "$out/build.log"
  exit 1
}

"$here/libpaspcre2_benchmark" "$@"
