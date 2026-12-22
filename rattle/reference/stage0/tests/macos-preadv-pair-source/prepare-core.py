#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
import pathlib,sys
src=pathlib.Path(sys.argv[1]).read_text()
mark='    pub struct FrozenFile {'
assert src.count(mark)==1
shim='''    // Private test-only positive invalid fd reaches the real kernel.
    pub fn fixture_pair_bad_fd(a: &mut [u8; 3], b: &mut [u8; 4]) -> isize {
        read_pair_prefix(2147483647, 0, a, b)
    }

'''
pathlib.Path(sys.argv[2]).write_text(src.replace(mark,shim+mark,1))
