#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
out="unit-tests/lib/examples"
mkdir -p "$out"

status=0
for program in examples/*/*.lpr; do
  if fpc -Mobjfpc -Sh -gh ${FPCFLAGS:-} -FU"$out" -FE"$out" -Fusource \
    "$program" >"$out/build.log" 2>&1; then
    echo "ok   $program"
  else
    echo "FAIL $program"
    cat "$out/build.log"
    status=1
  fi
done
exit $status
