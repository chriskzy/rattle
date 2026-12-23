#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
: "${ANTT:?Set ANTT to built checker}"
"$ANTT" check --no-cache "$root/rattle/bootstrap/arm64/proof/src/FrameOffsets.antt"
python3 "$here/mutants.py"
