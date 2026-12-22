
/tmp/rattled-lowmask.Kvs3VG/default.o:	file format mach-o arm64

Disassembly of section __TEXT,__text:

0000000000000000 <ltmp0>:
       0: 53001c00     	uxtb	w0, w0
       4: d65f03c0     	ret

0000000000000008 <_m13>:
       8: 53003000     	ubfx	w0, w0, #0, #13
       c: d65f03c0     	ret

0000000000000010 <_m31>:
      10: 53007800     	ubfx	w0, w0, #0, #31
      14: d65f03c0     	ret

0000000000000018 <_m16>:
      18: d29fffe1     	mov	x1, #0xffff             ; =65535
      1c: 8a010002     	and	x2, x0, x1
      20: aa0203e0     	mov	x0, x2
      24: d65f03c0     	ret

0000000000000028 <_m40>:
      28: d29fffe1     	mov	x1, #0xffff             ; =65535
      2c: f2bfffe1     	movk	x1, #0xffff, lsl #16
      30: f2c01fe1     	movk	x1, #0xff, lsl #32
      34: 8a010002     	and	x2, x0, x1
      38: aa0203e0     	mov	x0, x2
      3c: d65f03c0     	ret

0000000000000040 <_m63>:
      40: d29fffe1     	mov	x1, #0xffff             ; =65535
      44: f2bfffe1     	movk	x1, #0xffff, lsl #16
      48: f2dfffe1     	movk	x1, #0xffff, lsl #32
      4c: f2efffe1     	movk	x1, #0x7fff, lsl #48
      50: 8a010002     	and	x2, x0, x1
      54: aa0203e0     	mov	x0, x2
      58: d65f03c0     	ret
