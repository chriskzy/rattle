// SPDX-License-Identifier: LicenseRef-MITNC-1.0
fn test0() -> std::process::ExitCode {
    let mut state:u32 = std::hint::black_box(0x13579bdfu32);
    let mut a:u32=1; let mut b:u32=0;
    let mut blocks:u32=0;
    while blocks < 256u32 {
       let mut i:u32=0;
       while i < 5552u32 {
          state=wadd(wmul(state,1664525),1013904223);
          a=wadd(a,state>>24i32);
          a=a%65521u32;
          b=wadd(b,a);
          b=b%65521u32;
          i=i+1;
       }
       blocks=blocks+1;
    }
    if ((b<<16i32)|a)==734314223u32 {std::process::ExitCode::from(37)} else {std::process::ExitCode::from(1)}
}

fn test1() -> std::process::ExitCode {
    let mut state:u32 = std::hint::black_box(0x13579bdfu32);
    let mut a:u32=1; let mut b:u32=0;
    let mut blocks:u32=0;
    while blocks < 5552u32 {
       let mut i:u32=0;
       while i < 256u32 {
          state=wadd(wmul(state,1664525),1013904223);
          a=wadd(a,state>>24i32);
          b=wadd(b,a);
          i=i+1;
       }
       a=a%65521u32; b=b%65521u32;
       blocks=blocks+1;
    }
    if ((b<<16i32)|a)==734314223u32 {std::process::ExitCode::from(37)} else {std::process::ExitCode::from(1)}
}

fn test2() -> std::process::ExitCode {
    let mut state:u32 = std::hint::black_box(0x13579bdfu32);
    let mut a:u32=1; let mut b:u32=0;
    let mut blocks:u32=0;
    while blocks < 256u32 {
       let mut i:u32=0;
       while i < 5552u32 {
          state=wadd(wmul(state,1664525),1013904223);
          a=wadd(a,state>>24i32);
          b=wadd(b,a);
          i=i+1;
       }
       a=a%65521u32; b=b%65521u32;
       blocks=blocks+1;
    }
    if ((b<<16i32)|a)==734314223u32 {std::process::ExitCode::from(37)} else {std::process::ExitCode::from(1)}
}

fn test3() -> std::process::ExitCode {
    let mut state:u32 = std::hint::black_box(0x13579bdfu32);
    let mut a:u32=1; let mut b:u32=0;
    let mut blocks:u32=0;
    while blocks < 256u32 {
       let mut i:u32=0;
       while i < 1388u32 {
          state=wadd(wmul(state,1664525),1013904223);
          a=wadd(a,state>>24i32);
          b=wadd(b,a);
          state=wadd(wmul(state,1664525),1013904223);
          a=wadd(a,state>>24i32);
          b=wadd(b,a);
          state=wadd(wmul(state,1664525),1013904223);
          a=wadd(a,state>>24i32);
          b=wadd(b,a);
          state=wadd(wmul(state,1664525),1013904223);
          a=wadd(a,state>>24i32);
          b=wadd(b,a);
          i=i+1;
       }
       a=a%65521u32; b=b%65521u32;
       blocks=blocks+1;
    }
    if ((b<<16i32)|a)==734314223u32 {std::process::ExitCode::from(37)} else {std::process::ExitCode::from(1)}
}

fn test4() -> std::process::ExitCode {
    let mut state:u32 = std::hint::black_box(0x13579bdfu32);
    let mut a:u32=1; let mut b:u32=0;
    let mut blocks:u32=0;
    while blocks < 256u32 {
       let mut i:u32=0;
       while i < 1388u32 {
          state=wadd(wmul(state,1664525),1013904223);
          let x0=state>>24i32;
          state=wadd(wmul(state,1664525),1013904223);
          let x1=state>>24i32;
          state=wadd(wmul(state,1664525),1013904223);
          let x2=state>>24i32;
          state=wadd(wmul(state,1664525),1013904223);
          let x3=state>>24i32;
          b=wadd(b,wadd(wmul(a,4),wadd(wmul(x0,4),wadd(wmul(x1,3),wadd(wmul(x2,2),x3)))));
          a=wadd(a,wadd(wadd(x0,x1),wadd(x2,x3)));
          i=i+1;
       }
       a=a%65521u32; b=b%65521u32;
       blocks=blocks+1;
    }
    if ((b<<16i32)|a)==734314223u32 {std::process::ExitCode::from(37)} else {std::process::ExitCode::from(1)}
}

fn test5() -> std::process::ExitCode {
    let mut state:u32 = std::hint::black_box(0x13579bdfu32);
    let mut a:u32=1; let mut b:u32=0;
    let mut blocks:u32=0;
    while blocks < 256u32 {
       let mut i:u32=0;
       while i < 5552u32 {
          state=wadd(wmul(state,1664525),1013904223);
          a=wadd(a,state>>24i32);
          if a>=65521{a-=65521;}
          b=wadd(b,a);
          if b>=65521{b-=65521;}
          i=i+1;
       }
       blocks=blocks+1;
    }
    if ((b<<16i32)|a)==734314223u32 {std::process::ExitCode::from(37)} else {std::process::ExitCode::from(1)}
}


#[inline(always)] fn wadd(a:u32,b:u32)->u32{a.wrapping_add(b)}
#[inline(always)] fn wmul(a:u32,b:u32)->u32{a.wrapping_mul(b)}
fn main()->std::process::ExitCode {
  match std::env::args().nth(1).and_then(|x|x.bytes().next()) {
    Some(b'0')=>test0(),Some(b'1')=>test1(),Some(b'2')=>test2(),Some(b'3')=>test3(),Some(b'4')=>test4(),Some(b'5')=>test5(),_=>std::process::ExitCode::from(2)
  }
}
