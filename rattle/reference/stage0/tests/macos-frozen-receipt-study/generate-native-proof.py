#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Append a concrete trace using actual Darwin syscall/stat observations.
The native capture is a one-process control, not an authoritative filesystem
exclusivity proof and never supplies HostPinned or enables mmap. Nonzero
buffer/path addresses are normalized placeholders; this receipt model only
checks their nonzeroness, not pointer provenance.
"""
import pathlib,sys
source,observed,out=map(pathlib.Path,sys.argv[1:])
events={}
for line in observed.read_text().splitlines():
    k,*v=line.split();assert k not in events;events[k]=[int(x) for x in v]
assert set(events)=={'dir','parent','writer','wrote','first','reader','second','flags','final','readback'}
dir_,=events['dir'];writer,=events['writer'];reader,=events['reader'];wrote,=events['wrote'];status,fdflags=events['flags']
assert wrote==len(events['readback'])==5 and events['readback']==[100,101,102,103,104]
assert writer!=reader and (status&3)==0 and (fdflags&1)==1
def antlist(xs): return '[ '+', '.join(map(str,xs))+' ]'
def stat_record(x):
    raw=bytes(x);assert len(raw)==144
    n=lambda lo,hi:int.from_bytes(raw[lo:hi],'little')
    return f'record {{device = {n(0,4)}; mode = {n(4,6)}; links = {n(6,8)}; inode = {n(8,16)}; extent = {n(96,104)}}}'
def stat_event(key,fd):
    return f'abbrev live_{key}_stat : Stat\nlive_{key}_stat = '+stat_record(events[key])+f'\nabbrev live_{key}_exchange : Exchange\nlive_{key}_exchange = record {{request = record {{name = "fstat"; arguments = [ {fd}, 8192 ]; sent = []}}; result = pos 0; received = [ '+antlist(events[key]) +f' ]}}\npub live_{key}_decoded : stat_exchange '+str(fd)+f' live_{key}_exchange ≡ some live_{key}_stat\nlive_{key}_decoded = refl\n'
buf=source.read_text()+'\n'
buf+=f'abbrev live_desc : Description\nlive_desc = record fixture {{directory_fd = {dir_}}}\n'
for k,fd in [('parent',dir_),('first',writer),('second',reader),('final',reader)]:
    buf+=stat_event(k,fd)
buf+=f'''
abbrev live_create : Exchange
live_create = record {{ request = record {{name = "openat"; arguments = [ {dir_}, 4000, 0x01000b01, 0x180 ]; sent = [ private_name ]}}; received = []; result = pos {writer} }}
abbrev live_write : Exchange
live_write = record {{request = record {{name = "write"; arguments = [ {writer}, 1000, 5 ]; sent = [ [ 100, 101, 102, 103, 104 ] ]}}; received = []; result = pos {wrote} }}
abbrev live_chmod : Exchange
live_chmod = record {{request = record {{name = "fchmod"; arguments = [ {writer}, 0x100 ]; sent = []}}; received = []; result = pos 0}}
abbrev live_reopen : Exchange
live_reopen = record {{request = record {{name = "openat"; arguments = [ {dir_}, 4000, 0x01000100, 0 ]; sent = [ private_name ]}}; received = []; result = pos {reader}}}
abbrev live_unlink : Exchange
live_unlink = record {{request = record {{name = "unlinkat"; arguments = [ {dir_}, 4000, 0 ]; sent = [ private_name ]}}; received = []; result = pos 0}}
abbrev live_close : Exchange
live_close = record {{request = record {{name = "close"; arguments = [ {writer} ]; sent = []}}; received = []; result = pos 0}}

abbrev live_writer : OpenWriter
live_writer = record {{fd = {writer}; done = 5}}
abbrev live_reader : Reader
live_reader = record {{writer = {writer}; fd = {reader}; st = live_second_stat}}

abbrev live0 : Receipt
live0 = start 2
abbrev live1 : Receipt
live1 = record live0 {{phase = writing (record live_writer {{done = 0}})}}
abbrev live2 : Receipt
live2 = record live1 {{phase = writing live_writer}}
abbrev live3 : Receipt
live3 = record live2 {{phase = sealed live_writer live_first_stat}}
abbrev live4 : Receipt
live4 = record live3 {{phase = two_fds live_reader}}
abbrev live5 : Receipt
live5 = record live4 {{phase = unlinked live_reader}}
abbrev live6 : Receipt
live6 = record live5 {{phase = writer_closed live_reader}}
abbrev live7 : Receipt
live7 = record live6 {{phase = pinned (record live_reader {{st = live_final_stat}})}}

pub live_trace : Trace live_desc 2 live7
live_trace =
  pinned_after live6 live7 live_final_exchange
    (closed_after live5 live6 live_close
      (unlinked_after live4 live5 live_unlink
        (reopened live3 live4 live_reopen live_second_exchange (fcntl_for {reader} 3 {status}) (fcntl_for {reader} 1 {fdflags})
          (sealed_after live2 live3 live_chmod live_first_exchange
            (advanced live1 live2 live_write
              (created live0 live1 live_parent_exchange live_create initial refl) refl) refl) refl) refl) refl) refl
pub live_observed_bytes : offered_prefix live_desc 0 5 {antlist(events['readback'])} ≡ true
live_observed_bytes = refl
'''
out.write_text(buf)
