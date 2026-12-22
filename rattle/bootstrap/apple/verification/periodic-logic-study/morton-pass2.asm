
/tmp/rattled-rust-gap.hZ94uc/morton-pass2.o:	file format mach-o arm64

Disassembly of section __TEXT,__text:

0000000000000000 <ltmp0>:
       0: 2a0003e2     	mov	w2, w0
       4: d3403c40     	ubfx	x0, x2, #0, #16
       8: 2a0103e2     	mov	w2, w1
       c: d3403c41     	ubfx	x1, x2, #0, #16
      10: aa018001     	orr	x1, x0, x1, lsl #32
      14: aa012022     	orr	x2, x1, x1, lsl #8
      18: 92009c40     	and	x0, x2, #0xff00ff00ff00ff
      1c: aa001002     	orr	x2, x0, x0, lsl #4
      20: 9200cc40     	and	x0, x2, #0xf0f0f0f0f0f0f0f
      24: d37ef401     	lsl	x1, x0, #2
      28: aa010002     	orr	x2, x0, x1
      2c: 9200e440     	and	x0, x2, #0x3333333333333333
      30: 52800021     	mov	w1, #0x1                ; =1
      34: aa000401     	orr	x1, x0, x0, lsl #1
      38: 9200f020     	and	x0, x1, #0x5555555555555555
      3c: 2a0003e1     	mov	w1, w0
      40: d360fc02     	lsr	x2, x0, #32
      44: 2a0203e0     	mov	w0, w2
      48: 52800022     	mov	w2, #0x1                ; =1
      4c: 2a000420     	orr	w0, w1, w0, lsl #1
      50: d65f03c0     	ret
