// SPDX-License-Identifier: Apache-2.0
use std::{fs::{self, OpenOptions}, io::Write, os::unix::{fs::{FileExt, OpenOptionsExt, PermissionsExt}, io::AsRawFd}};
#[repr(C)]
struct Stamp { sec: i64, ns: i64 }
unsafe extern "C" { fn clock_gettime(clock: u32, stamp: *mut Stamp) -> i32; }
fn clock(clock: u32) -> u64 {
    let mut stamp = Stamp { sec: 0, ns: 0 };
    assert_eq!(unsafe { clock_gettime(clock, &mut stamp) }, 0);
    assert!(stamp.sec >= 0 && (0..1_000_000_000).contains(&stamp.ns));
    (stamp.sec as u64).checked_mul(1_000_000_000).unwrap() + stamp.ns as u64
}
fn value(i: usize) -> u8 { ((i*17+(i/256)*13+(i/65536)*71+3)%256) as u8 }
fn main() {
    let mode=std::env::args().nth(1).unwrap();
    let arena_mode=match mode.as_str() { "arena"=>true, "scratch"=>false, _=>panic!("mode") };
    let data:Vec<u8>=(0..262144).map(value).collect();
    fs::create_dir("arena-fixture").unwrap();
    fs::set_permissions("arena-fixture",fs::Permissions::from_mode(0o700)).unwrap();
    let path="arena-fixture/.rattled-frozen";
    let mut writer=OpenOptions::new().write(true).create_new(true).mode(0o600).open(path).unwrap();
    writer.write_all(&data).unwrap();
    writer.set_permissions(fs::Permissions::from_mode(0o400)).unwrap();
    let reader=OpenOptions::new().read(true).open(path).unwrap();
    assert_ne!(reader.as_raw_fd(), writer.as_raw_fd());
    fs::remove_file(path).unwrap(); drop(writer);
    let mut arena=vec![0u8;16777216];
    let mut scratch=[0u8;256];
    let mut sum=0u64;
    let wall_start=clock(6); let cpu_start=clock(12);
    for round in 0..64usize {
        let offset=((round*3+1)%4)*65536;
        if arena_mode { reader.read_exact_at(&mut arena[..65536],offset as u64).unwrap(); }
        for tile in 0..256usize {
            let local=(tile*29+round*11+7)%256;
            let relative=tile*256+local;
            let sample=if arena_mode { arena[relative] } else {
                reader.read_exact_at(&mut scratch,(offset+tile*256) as u64).unwrap(); scratch[local]
            };
            assert_eq!(sample,data[offset+relative]);
            sum+=sample as u64;
        }
    }
    let cpu=clock(12)-cpu_start; let wall=clock(6)-wall_start;
    drop(reader); fs::remove_dir("arena-fixture").unwrap();
    let mut out=std::io::stdout().lock();
    for v in [cpu,wall,sum] {out.write_all(&v.to_le_bytes()).unwrap()}
}
