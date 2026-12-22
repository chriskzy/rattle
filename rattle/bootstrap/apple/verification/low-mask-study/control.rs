#[unsafe(no_mangle)] pub extern "C" fn m8(x:u32)->u32 { x&0xff }
#[unsafe(no_mangle)] pub extern "C" fn m13(x:u32)->u32 { x&0x1fff }
#[unsafe(no_mangle)] pub extern "C" fn m31(x:u32)->u32 { x&0x7fffffff }
#[unsafe(no_mangle)] pub extern "C" fn m16(x:u64)->u64 { x&0xffff }
#[unsafe(no_mangle)] pub extern "C" fn m40(x:u64)->u64 { x&0xffffffffff }
#[unsafe(no_mangle)] pub extern "C" fn m63(x:u64)->u64 { x&0x7fffffffffffffff }
