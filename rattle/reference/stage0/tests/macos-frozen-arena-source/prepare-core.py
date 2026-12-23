#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Generate a temporary test-only extension; never edit production core.rt."""
from pathlib import Path
import argparse
p=argparse.ArgumentParser();p.add_argument('production',type=Path);p.add_argument('fixture',type=Path);a=p.parse_args()
assert a.production.resolve()!=a.fixture.resolve()
source=a.production.read_text();anchor='        /// Consume ownership and release the original anonymous range.\n'
assert source.count(anchor)==1 and 'fixture_bad_fd' not in source
shim='''        // Native fixture only; invoke real kernel EBADF via the exact private transfer helper.
        pub fn fixture_bad_fd(&mut self) -> isize { self.transfer(-1, 0, 1) }

'''
a.fixture.write_text(source.replace(anchor,shim+anchor))
