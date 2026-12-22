
/tmp/rattled-lowmask.Kvs3VG/base.o:	file format mach-o arm64

Disassembly of section __TEXT,__text:

0000000000000000 <ltmp0>:
       0: 52801fe1     	mov	w1, #0xff               ; =255
       4: 0a010002     	and	w2, w0, w1
       8: 2a0203e0     	mov	w0, w2
       c: d65f03c0     	ret

0000000000000010 <_m13>:
      10: 5283ffe1     	mov	w1, #0x1fff             ; =8191
      14: 0a010002     	and	w2, w0, w1
      18: 2a0203e0     	mov	w0, w2
      1c: d65f03c0     	ret

0000000000000020 <_m31>:
      20: 529fffe1     	mov	w1, #0xffff             ; =65535
      24: 72afffe1     	movk	w1, #0x7fff, lsl #16
      28: 0a010002     	and	w2, w0, w1
      2c: 2a0203e0     	mov	w0, w2
      30: d65f03c0     	ret

0000000000000034 <_m16>:
      34: d29fffe1     	mov	x1, #0xffff             ; =65535
      38: 8a010002     	and	x2, x0, x1
      3c: aa0203e0     	mov	x0, x2
      40: d65f03c0     	ret

0000000000000044 <_m40>:
      44: d29fffe1     	mov	x1, #0xffff             ; =65535
      48: f2bfffe1     	movk	x1, #0xffff, lsl #16
      4c: f2c01fe1     	movk	x1, #0xff, lsl #32
      50: 8a010002     	and	x2, x0, x1
      54: aa0203e0     	mov	x0, x2
      58: d65f03c0     	ret

000000000000005c <_m63>:
      5c: d29fffe1     	mov	x1, #0xffff             ; =65535
      60: f2bfffe1     	movk	x1, #0xffff, lsl #16
      64: f2dfffe1     	movk	x1, #0xffff, lsl #32
      68: f2efffe1     	movk	x1, #0x7fff, lsl #48
      6c: 8a010002     	and	x2, x0, x1
      70: aa0203e0     	mov	x0, x2
      74: d65f03c0     	ret
