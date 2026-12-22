# Integration with existing arithmetic lanes

Exact integration parent: `b703bce4e1e2baaf4c4e668e144c4bf536439c8d`.
The rotation decoder chain preserves existing signed shifted arithmetic
and immediate-decoder precedence, adding only the exact ROR/EXTR alias
and bounded W rotation window cases. The signed-power literal optimizer
remains first; the rotate optimizer follows. Terminal rotation
retarget runs after the existing unsigned ALU/MADD/range and optional
signed-power ABI retargets. Word terminal commutativity metadata is
unchanged.

Cold combined library admitted 131 declarations, zero rejected and
zero holes. Every real rotation build (timed fixture, five edge groups,
and dynamic fallback) admitted 3/0/0 and matched its isolated object
bytes. Native edge replay passed 19,398,656 checks. Both original
timing objects are byte-identical to the measured isolated candidates;
the signed default object also matches its original default parent.
All eight signed-family objects (64 exports) admitted 3/0/0 each,
matched their isolated bytes, and passed 16,813,120 direct native oracle
checks. Thus the integrated compiler emits the same machine instructions
as the measured candidates, not a different optimization variant.

Both guard modules passed (rotation 13/0/0, signed-power 19/0/0); all
eight deliberate guard mutations were refused. A stale rotation test
list import was restored. Prior range, affine, and MADD object fixtures
all admitted 3/0/0; 7,867,950 native dependent oracle comparisons passed
for range and affine against previous arms and Rust. Timings were not
reused from this concurrent verification run; original measured
numbers remain attached to the byte-identical timing objects.

Zero-divisor and unconstrained INT_MIN/-1 signed negative fixtures both
remained correctly refused: 2 admitted, 1 rejected, zero holes, no
object emitted. This confirms the rotation decoder did not weaken the
existing signed arithmetic proof gates.
