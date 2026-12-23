// SPDX-License-Identifier: LicenseRef-MITNC-1.0
// macOS kernel control only. No native Rattle preadv emission is claimed.
use std::{fs::OpenOptions, io::{Seek, SeekFrom, Write}, os::fd::AsRawFd, os::raw::c_void};
#[repr(C)]
struct IoVec { addr: *mut c_void, len: usize }
unsafe extern "C" { fn preadv(fd:i32, iov:*const IoVec, count:i32, offset:i64)->isize; }
fn pair(fd:i32, a:&mut [u8], b:&mut [u8], off:i64)->isize {
    let desc = [IoVec{addr:a.as_mut_ptr().cast(),len:a.len()},IoVec{addr:b.as_mut_ptr().cast(),len:b.len()}];
    // Live, initialized, disjoint &mut borrows and stack descriptor survive call.
    unsafe { preadv(fd, desc.as_ptr(), 2, off) }
}
fn main() {
    let path = std::env::args().nth(1).expect("private fixture path");
    let mut file = OpenOptions::new().read(true).write(true).create_new(true).open(&path).unwrap();
    let data: Vec<u8> = (0..262_144u32).map(|n| ((n*71 + n/17 + n/1024)%251) as u8).collect();
    file.write_all(&data).unwrap(); file.seek(SeekFrom::Start(1234)).unwrap();
    let mut tests=0u32;
    for &(first,second) in &[(3,4),(1,8),(256,256),(32768,32768),(15,65)] {
        let mut offsets = vec![0,1,17,1234,65536,131072,data.len()-first-second,data.len()-first,data.len()-1,data.len(),data.len()+1];
        for tail in 0..=(first+second).min(512) {offsets.push(data.len()-tail);}
        for offset in offsets {
            let mut a=vec![0xaa;first];let mut b=vec![0xbb;second];
            let available=data.len().saturating_sub(offset).min(first+second);
            let n=pair(file.as_raw_fd(), &mut a, &mut b, offset as i64);
            assert_eq!(n,available as isize);
            let na=available.min(first);let nb=available-na;
            if na != 0 {assert_eq!(&a[..na],&data[offset..offset+na]);}
            if nb != 0 {assert_eq!(&b[..nb],&data[offset+na..offset+na+nb]);}
            assert!(a[na..].iter().all(|&v|v==0xaa));
            assert!(b[nb..].iter().all(|&v|v==0xbb));
            assert_eq!(file.stream_position().unwrap(),1234);
            tests+=1;
        }
    }
    let mut a=[0xaa;3];let mut b=[0xbb;4];
    assert_eq!(pair(-1,&mut a,&mut b,17),-1);
    assert_eq!(std::io::Error::last_os_error().raw_os_error(),Some(9));
    assert_eq!(a,[0xaa;3]);assert_eq!(b,[0xbb;4]);
    assert_eq!(pair(file.as_raw_fd(),&mut a,&mut b,-1),-1);
    assert_eq!(std::io::Error::last_os_error().raw_os_error(),Some(22));
    assert_eq!(a,[0xaa;3]);assert_eq!(b,[0xbb;4]);
    drop(file); std::fs::remove_file(path).unwrap();
    println!("{tests} complete/partial/EOF offset cases and two error cases passed; unchanged file position and unread tails");
}
