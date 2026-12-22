<!-- SPDX-License-Identifier: LicenseRef-MITNC-1.0 -->
# Packed ARM64 casts from ordinary Rattle source

On ARM64 macOS with Bash 5, the GNU tools on PATH, Xcode command-line
tools and built AnTT, run:

```sh
export ANTT="$PWD/antt/target/release/antt"
bash rattle/reference/stage0/tests/macos-packed-source/check.sh
```

The script extends the minimal Apple core, compiles normal source through
the reference frontend and ARM64 backend and checks the generated-image
proof. It refuses any skipped items or stubs, verifies the signature,
requires exactly one SCVTF.4S and one UCVTF.4S and runs the resulting native
binary. Exit 37 means all eight exact float-bit checks passed: signed
negative, zero, 2^24+1 tie, INT32_MIN, and unsigned zero, tie, 2^31, UINT32_MAX.
Verified on M4 Max, 2026-12-22. The backend separately passed a cold
1,560-declaration check, no rejections or holes.

The reference frontend is used with its existing --unproved source-to-MIR
contract marker; the ARM64 backend and generated image checks are not
disabled. This does not certify the full optimizing compiler or ordinary
standard-library SIMD casts, and is not a throughput benchmark. The
production-lower spelling is kept consistent but has not been built.
