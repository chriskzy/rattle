// SPDX-License-Identifier: LicenseRef-MITNC-1.0
fn main() {
    let mut state: u32 = 0x98765432;
    let mut acc: u32 = 0;
    for _ in 0..1000000 {
        let a = std::hint::black_box(state);
        let b = a.wrapping_add(0x12345678);
        let c = a.wrapping_add(0x87654321);
        let d = a.wrapping_add(0x5fe3d2c1);
        for x in [a,b,c,d] {
            acc = acc.wrapping_add((x as f32).to_bits());
        }
        state = state.wrapping_add(0x9e3779b9);
    }
    std::process::exit(if acc == 0xb95b154f {37} else {1});
}
