
/tmp/rattled-rust-gap.hZ94uc/morton-before.o:	file format mach-o arm64

Disassembly of section __TEXT,__text:

0000000000000000 <ltmp0>:
       0: 2a0003e2     	mov	w2, w0
       4: d3403c40     	ubfx	x0, x2, #0, #16
       8: 2a0103e2     	mov	w2, w1
       c: d3403c41     	ubfx	x1, x2, #0, #16
      10: d3607c22     	lsl	x2, x1, #32
      14: aa020001     	orr	x1, x0, x2
      18: d378dc20     	lsl	x0, x1, #8
      1c: aa000022     	orr	x2, x1, x0
      20: d2801fe0     	mov	x0, #0xff               ; =255
      24: f2a01fe0     	movk	x0, #0xff, lsl #16
      28: f2c01fe0     	movk	x0, #0xff, lsl #32
      2c: f2e01fe0     	movk	x0, #0xff, lsl #48
      30: 8a000041     	and	x1, x2, x0
      34: d37cec20     	lsl	x0, x1, #4
      38: aa000022     	orr	x2, x1, x0
      3c: d281e1e0     	mov	x0, #0xf0f              ; =3855
      40: f2a1e1e0     	movk	x0, #0xf0f, lsl #16
      44: f2c1e1e0     	movk	x0, #0xf0f, lsl #32
      48: f2e1e1e0     	movk	x0, #0xf0f, lsl #48
      4c: 8a000041     	and	x1, x2, x0
      50: d37ef420     	lsl	x0, x1, #2
      54: aa000022     	orr	x2, x1, x0
      58: d2866660     	mov	x0, #0x3333             ; =13107
      5c: f2a66660     	movk	x0, #0x3333, lsl #16
      60: f2c66660     	movk	x0, #0x3333, lsl #32
      64: f2e66660     	movk	x0, #0x3333, lsl #48
      68: 8a000041     	and	x1, x2, x0
      6c: 52800020     	mov	w0, #0x1                ; =1
      70: d37ff822     	lsl	x2, x1, #1
      74: aa020020     	orr	x0, x1, x2
      78: d28aaaa1     	mov	x1, #0x5555             ; =21845
      7c: f2aaaaa1     	movk	x1, #0x5555, lsl #16
      80: f2caaaa1     	movk	x1, #0x5555, lsl #32
      84: f2eaaaa1     	movk	x1, #0x5555, lsl #48
      88: 8a010002     	and	x2, x0, x1
      8c: 2a0203e0     	mov	w0, w2
      90: d360fc41     	lsr	x1, x2, #32
      94: 2a0103e2     	mov	w2, w1
      98: 52800021     	mov	w1, #0x1                ; =1
      9c: 531f7843     	lsl	w3, w2, #1
      a0: 2a030001     	orr	w1, w0, w3
      a4: 2a0103e0     	mov	w0, w1
      a8: d65f03c0     	ret
