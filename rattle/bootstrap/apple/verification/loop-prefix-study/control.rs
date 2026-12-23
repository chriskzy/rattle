#[no_mangle]
pub extern "C" fn raw_loop(seed: u32) -> u32 {
    let mut x = seed;
    let mut i = 0u32;
    while i < 1000 {
        x = x.wrapping_add(3);
        i += 1;
    }
    x
}
