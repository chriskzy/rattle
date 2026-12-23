#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
: "${LEAN:?Set LEAN to the official Lean 4.24.0 executable}"
"$LEAN" --version
for file in Reciprocal BitVector LoopAlgebra; do "$LEAN" "$here/$file.lean"; done
python3 "$here/mutants.py"
