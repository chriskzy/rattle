
/tmp/rattled-rust-gap.hZ94uc/morton-pass1.o:	file format mach-o arm64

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
      20: 92009c40     	and	x0, x2, #0xff00ff00ff00ff
      24: d37cec01     	lsl	x1, x0, #4
      28: aa010002     	orr	x2, x0, x1
      2c: 9200cc40     	and	x0, x2, #0xf0f0f0f0f0f0f0f
      30: d37ef401     	lsl	x1, x0, #2
      34: aa010002     	orr	x2, x0, x1
      38: 9200e440     	and	x0, x2, #0x3333333333333333
      3c: 52800021     	mov	w1, #0x1                ; =1
      40: d37ff802     	lsl	x2, x0, #1
      44: aa020001     	orr	x1, x0, x2
      48: 9200f020     	and	x0, x1, #0x5555555555555555
      4c: 2a0003e1     	mov	w1, w0
      50: d360fc02     	lsr	x2, x0, #32
      54: 2a0203e0     	mov	w0, w2
      58: 52800022     	mov	w2, #0x1                ; =1
      5c: 531f7803     	lsl	w3, w0, #1
      60: 2a030020     	orr	w0, w1, w3
      64: d65f03c0     	ret
