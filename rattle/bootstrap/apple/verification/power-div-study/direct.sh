#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
# Diagnostic assembly only; never feed it to the production compiler.
set -euo pipefail
out=$(cd "${1:?Supply receipts from run.sh}" && pwd)
mkdir "$out/direct"
for n in div32 div64 div32_edge; do ln -s "$out/$n-base.dylib" "$out/direct/$n-base.dylib"; done
for n in div32 div64 div32_edge rem32 rem64 rem64_edge; do
  case "$n" in
    div32) op='lsr w0, w0, #8';;
    div64) op='lsr x0, x0, #32';;
    div32_edge) op='lsr w0, w0, #31';;
    rem32) op='uxtb w0, w0';;
    rem64) op='ubfx x0, x0, #0, #32';;
    rem64_edge) op='ubfx x0, x0, #0, #63';;
  esac
  printf '.text\n.p2align 2\n.globl _%s\n_%s:\n  %s\n  ret\n' "$n" "$n" "$op" > "$out/direct/$n.s"
  xcrun clang -dynamiclib "$out/direct/$n.s" -o "$out/direct/$n-opt.dylib"
done
for i in 0 1 2 4 5 6; do "$out/latency" "$i" "$out/direct" "$out/rust.dylib" > "$out/direct-latency-$i.csv"; done
