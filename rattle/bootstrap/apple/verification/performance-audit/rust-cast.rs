// SPDX-License-Identifier: LicenseRef-MITNC-1.0
// Copyright (c) 2026 Chris Keasey
// Scope and prior permissions: see RATTLED.md.

#![no_std]
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rust_auto(src: *const i32, dst: *mut f32, n: usize) {
    // Test caller supplies distinct, valid, initialized arrays.
    let input = unsafe { core::slice::from_raw_parts(src, n) };
    let output = unsafe { core::slice::from_raw_parts_mut(dst, n) };
    for (x, y) in input.iter().zip(output) {
        *y = *x as f32;
    }
}
