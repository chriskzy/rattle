#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Compare exact Mach-O text and independently decode the selected GOT site."""
import argparse
import pathlib
import re
import struct
import subprocess


def macho(path):
    data = path.read_bytes()
    magic, _, _, _, ncmds, _, _, _ = struct.unpack_from('<8I', data)
    assert magic == 0xfeedfacf
    sections = {}
    offset = 32
    for _ in range(ncmds):
        cmd, size = struct.unpack_from('<2I', data, offset)
        assert size >= 8 and offset + size <= len(data)
        if cmd == 0x19:
            nsects = struct.unpack_from('<I', data, offset + 64)[0]
            for i in range(nsects):
                pos = offset + 72 + 80 * i
                section, segment, va, extent, off = struct.unpack_from('<16s16sQQI', data, pos)
                key = (segment.rstrip(b'\0').decode(), section.rstrip(b'\0').decode())
                sections[key] = (va, extent, off, data[off:off+extent])
        offset += size
    return sections


def pread_slot(path):
    listing = subprocess.check_output(['otool', '-Iv', str(path)], text=True)
    rows = re.findall(r'^(0x[\da-fA-F]+)\s+\d+\s+_pread$', listing, re.M)
    assert len(rows) == 1, rows
    return int(rows[0], 16)


def mov_fixed(value, register):
    return [((0xd2800000 if i == 0 else 0xf2800000) | (i << 21 if i else 0) | ((value >> (16*i) & 0xffff) << 5) | register) for i in range(4)]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('baseline', type=pathlib.Path)
    parser.add_argument('candidate', type=pathlib.Path)
    args = parser.parse_args()
    before, after = macho(args.baseline), macho(args.candidate)
    for name in [('__TEXT', '__text'), ('__DATA_CONST', '__got')]:
        assert before[name][:3] == after[name][:3], (name, before[name][:3], after[name][:3])
    assert before[('__DATA_CONST','__got')] == after[('__DATA_CONST','__got')]
    va, size, off, baseline = before[('__TEXT', '__text')]
    candidate = after[('__TEXT', '__text')][3]
    assert len(baseline) == len(candidate) == size
    positions = [i for i, (a,b) in enumerate(zip(baseline,candidate)) if a!=b]
    assert positions, 'candidate did not select a new emitted path'
    site = positions[0] // 4 * 4
    assert positions[-1] < site + 48
    assert baseline[:site] == candidate[:site] and baseline[site+48:] == candidate[site+48:]
    old = list(struct.unpack_from('<12I', baseline, site))
    new = list(struct.unpack_from('<12I', candidate, site))
    slot = pread_slot(args.baseline)
    assert slot == pread_slot(args.candidate)
    site_pc = va + site
    image_base = va - off
    old_expected = [0x10000010] + mov_fixed(site_pc-image_base,17) + [0xcb110210] + mov_fixed(slot-image_base,17) + [0x8b110210,0xf9400210]
    assert old == old_expected, (list(map(hex,old)), list(map(hex,old_expected)))
    assert new[0] & 0x9f00001f == 0x10000010, hex(new[0])
    displacement = ((new[0] >> 29) & 3) + (((new[0] >> 5) & 0x7ffff) << 2)
    if displacement >= 1 << 20:
        displacement -= 1 << 21
    assert site_pc+displacement == slot, (hex(site_pc), displacement, hex(slot))
    assert new[1:] == [0xf9400210,0x1400000a] + [0xd503201f]*9, list(map(hex,new))
    assert site_pc+8+4*10 == site_pc+48
    print(f'Identical text outside one 48-byte pread GOT site; {len(positions)} bytes changed, site={site_pc:#x}, target={slot:#x}, ADR delta={displacement}, exact B target={site_pc+48:#x}.')
    print('Old GOT address rebuild:', ' '.join(f'{x:08x}' for x in old))
    print('New ADR/LDR/B+9 NOPs:', ' '.join(f'{x:08x}' for x in new))


if __name__ == '__main__':
    main()
