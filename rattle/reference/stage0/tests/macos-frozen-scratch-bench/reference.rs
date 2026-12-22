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
fn main() {
    let data: [u8; 256] = std::array::from_fn(|i| ((i * 17 + 3) % 256) as u8);
    fs::create_dir("frozen-bench").unwrap();
    fs::set_permissions("frozen-bench", fs::Permissions::from_mode(0o700)).unwrap();
    let path = "frozen-bench/.rattled-frozen";
    let mut writer = OpenOptions::new().write(true).create_new(true).mode(0o600).open(path).unwrap();
    writer.write_all(&data).unwrap();
    writer.set_permissions(fs::Permissions::from_mode(0o400)).unwrap();
    let reader = OpenOptions::new().read(true).open(path).unwrap();
    assert_ne!(reader.as_raw_fd(), writer.as_raw_fd());
    fs::remove_file(path).unwrap();
    drop(writer);
    let mut scratch = [0u8; 256];
    let mut sum = 0u64;
    let wall_start = clock(6);
    let cpu_start = clock(12);
    for j in 0..16384 {
        let index = (j*29+7) % 256;
        reader.read_exact_at(&mut scratch, 0).unwrap();
        let sample = scratch[index];
        assert_eq!(sample, data[index]);
        sum += sample as u64;
    }
    let cpu = clock(12) - cpu_start;
    let wall = clock(6) - wall_start;
    drop(reader);
    fs::remove_dir("frozen-bench").unwrap();
    let mut out = std::io::stdout().lock();
    for v in [cpu, wall, sum] { out.write_all(&v.to_le_bytes()).unwrap() }
}
