// SPDX-License-Identifier: LicenseRef-MITNC-1.0
use std::{fs::{self, OpenOptions},io::Write,os::unix::{fs::{FileExt,OpenOptionsExt,PermissionsExt},io::AsRawFd},os::raw::c_void};
#[repr(C)]
struct Stamp { sec:i64, ns:i64 }
#[repr(C)]
struct IoVec { addr:*mut c_void, len:usize }
unsafe extern "C" { fn clock_gettime(clock:u32, stamp:*mut Stamp)->i32; fn preadv(fd:i32,iov:*const IoVec,count:i32,offset:i64)->isize; }
fn clock(c:u32)->u64 { let mut t=Stamp{sec:0,ns:0};assert_eq!(unsafe{clock_gettime(c,&mut t)},0);assert!(t.sec>=0&&(0..1_000_000_000).contains(&t.ns));t.sec as u64*1_000_000_000+t.ns as u64 }
fn value(i:usize)->u8 { ((i*17+(i/256)*13+(i/65536)*71+3)%256) as u8 }
fn pair(fd:i32, a:&mut [u8], b:&mut [u8], off:i64)->isize {let d=[IoVec{addr:a.as_mut_ptr().cast(),len:a.len()},IoVec{addr:b.as_mut_ptr().cast(),len:b.len()}]; unsafe{preadv(fd,d.as_ptr(),2,off)} }
fn main(){
    let mode=std::env::args().nth(1).unwrap();let vectored=match mode.as_str(){"vectored"=>true,"scratch"=>false,_=>panic!("mode")};
    let data:Vec<u8>=(0..262144).map(value).collect();
    fs::create_dir("pair-fixture").unwrap();fs::set_permissions("pair-fixture",fs::Permissions::from_mode(0o700)).unwrap();
    let path="pair-fixture/.rattled-frozen";let mut w=OpenOptions::new().write(true).create_new(true).mode(0o600).open(path).unwrap();
    w.write_all(&data).unwrap();w.set_permissions(fs::Permissions::from_mode(0o400)).unwrap();
    let reader=OpenOptions::new().read(true).open(path).unwrap();assert_ne!(reader.as_raw_fd(),w.as_raw_fd());fs::remove_file(path).unwrap();drop(w);
    let mut a=[0u8;128];let mut b=[0u8;128];let mut sum=0u64;let cpu0=clock(12);let wall0=clock(6);
    for r in 0..16384usize {
        let off=((r*31+17)%1024)*256;
        if vectored { assert_eq!(pair(reader.as_raw_fd(),&mut a,&mut b,off as i64),256); }
        else { reader.read_exact_at(&mut a,off as u64).unwrap();reader.read_exact_at(&mut b,(off+128) as u64).unwrap(); }
        let i=(r*17+3)%128;assert_eq!(a[i],data[off+i]);assert_eq!(b[i],data[off+128+i]);sum+=a[i] as u64+b[i] as u64;
    }
    let cpu=clock(12)-cpu0;let wall=clock(6)-wall0;
    drop(reader);fs::remove_dir("pair-fixture").unwrap();let mut out=std::io::stdout().lock();
    for v in [cpu,wall,sum] {out.write_all(&v.to_le_bytes()).unwrap();}
}
