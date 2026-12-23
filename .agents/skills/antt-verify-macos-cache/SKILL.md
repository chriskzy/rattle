---
name: antt-verify-macos-cache
description: Verify Darwin executable identity and actual AnTT persistent cache behavior.
---
Coverage: antt-process-sys::executable_cdhash and antt-elab::artifact::linker_build_id/build_stamp; source identity, copied signed binary, re-sign invalidation, and transitive proof rejection.
Run on Apple Silicon after building AnTT:
`python3 antt/verification/macos-cache/check.py antt/target/release/antt`
The check uses a disposable directory; no shared cache is touched. It relies on XNU's process text-vnode CDHash and the existing artifact validation. It checks real native observations, not a formal proof of the OS/hash implementation. No claim is made for Linux regressions or unsigned binaries that cannot execute on ARM64.
