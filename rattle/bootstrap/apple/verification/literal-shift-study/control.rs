#[unsafe(no_mangle)] pub extern "C" fn l32(x:u32)->u32 {x<<7}
#[unsafe(no_mangle)] pub extern "C" fn r32(x:u32)->u32 {x>>13}
#[unsafe(no_mangle)] pub extern "C" fn l64(x:u64)->u64 {x<<17}
#[unsafe(no_mangle)] pub extern "C" fn r64(x:u64)->u64 {x>>27}
#[unsafe(no_mangle)] pub extern "C" fn wrapped32(x:u32)->u32 {x.wrapping_shl(37)}
#[unsafe(no_mangle)] pub extern "C" fn wrapped64(x:u64)->u64 {x.wrapping_shr(99)}
