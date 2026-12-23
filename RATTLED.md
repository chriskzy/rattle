# Rattled

An independent Apple Silicon-focused fork of Anthropic's Rattle research
compiler and AnTT, with emphasis on high-performance numerical computing,
verified native Arm64 code, and practical compiler iteration.

Our [performance audit and plan](rattle/bootstrap/apple/verification/performance-audit/README.md)
separates native hardware controls from verified source-generated runtime
results. The experimental port is not ready for production deployment.

## Licensing

This is a mixed-licence fork. The upstream Rattle and AnTT source,
copyright notices, third-party work and applicable dependencies retain
their existing permissions and obligations (including the original
[Apache-2.0 LICENSE](LICENSE) and [NOTICE](NOTICE)). No upstream permission
is revoked or replaced by this fork.

The [MIT + NO CLAUDE License (MITNC-1.0)](LICENSE-RATTLED) is adopted
for original Rattled-owned contributions to the extent that their
rights holder can license them. Standalone new fork-specific source,
documentation, and benchmarks should be explicitly identified with
`SPDX-License-Identifier: LicenseRef-MITNC-1.0` (or an equivalent
documented designation); retain all applicable prior notices and permissions.
When modifying inherited or third-party files, keep their existing notices
and distinguish original fork contributions from inherited portions.
Do not apply the custom licence to work whose rights are not owned or
licensed for such reuse.

The original fork-authored README and code in
`rattle/bootstrap/apple/verification/performance-audit/` are designated
under MITNC-1.0 for future distributions to the extent of rights held.
Existing grants from earlier distributions are unaffected. The custom
licence is source-available, not OSI-approved open source; it does not
override independent rights a recipient already holds under upstream
licences. No claim is made about enforceability in a particular jurisdiction.

The MITNC template is from [the-shop/mitnc](https://github.com/the-shop/mitnc/blob/c60939f0d38bcd3368c16680de33d2cf96adb87a/LICENSE).
