#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
source "$(dirname "$0")/../modules.sh"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
cd "$out"

try_batch() {
  printf '%s\n' "${room:-serial}" >> "$1.attempts"
  case "$1:${room:-serial}" in
    second:4GiB|serial:4GiB|serial:8GiB) return 1;;
  esac
  printf '<%s>\n' "${@:2}"
}
export -f try_batch

JOBS=4 JOB_MEMORY=4 each try_batch <<'CALLS' | sort > actual
first 10 20
second two;words can't
serial last
CALLS
printf '%s\n' '<10>' '<20>' "<can't>" '<last>' '<two;words>' | sort > expected
diff -u expected actual
printf '%s\n' 4GiB > expected
cmp expected first.attempts
printf '%s\n' 4GiB 8GiB > expected
cmp expected second.attempts
printf '%s\n' 4GiB 8GiB serial > expected
cmp expected serial.attempts
each try_batch </dev/null > empty
test ! -s empty
if printf '%s\n' 'first last' | JOBS=1 each false; then
  echo "The serial failure should be returned to the caller." >&2
  exit 1
fi
echo "Stage0 batch retries and argument handling passed."
