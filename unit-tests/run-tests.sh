#!/usr/bin/env bash
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(dirname "$here")"
out="$here/lib"
mkdir -p "$out"

fpc -Mobjfpc -Sh -gl -gh -Cr -Co -Ci -Ct ${FPCFLAGS:-} -FU"$out" -FE"$out" \
  -Fu"$root/source" -Fu"$root/pascalutils/source" -Fi"$here" \
  "$here/libpaspcre2_testproject.lpr" >"$out/build.log" 2>&1 || {
  cat "$out/build.log"
  exit 1
}

cd "$here"
log="$out/run.log"
heap="$out/heap.log"
rm -f "$heap"
HEAPTRC="log=$heap" "$out/libpaspcre2_testproject" -a --format=plain "$@" \
  | tee "$log"

grep -q '^Number of errors:    0$' "$log"
grep -q '^Number of failures:  0$' "$log"

leaks="$(grep -m1 'unfreed memory blocks' "$heap" || true)"
if [ -n "$leaks" ] && ! grep -q '^0 unfreed memory blocks' "$heap"; then
  echo "heaptrc: $leaks (details: $heap)" >&2
  [ "${LEAK_CHECK:-0}" = "1" ] && exit 1
fi
exit 0
