#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
bash "$here/../../build.sh" --object macos "$here/counts.rt" "$out/counts.o"
xcrun clang -O3 -Wall -Wextra -Werror "$here/oracle.c" "$out/counts.o" -o "$out/oracle"
"$out/oracle"
# Require that a non-zero signed count really skips the redundant register copy.
otool -tvV "$out/counts.o" | awk '
  /^_reuse_count:$/ { body=1; next }
  body && /lsr/ { shift=1 }
  body && !shift && /mov[[:space:]]+w[0-9]+,[[:space:]]+w[0-9]+/ { copied=1 }
  body && /[[:space:]]ret([[:space:]]|$)/ { body=0 }
  END { exit !(shift && !copied) }
'
