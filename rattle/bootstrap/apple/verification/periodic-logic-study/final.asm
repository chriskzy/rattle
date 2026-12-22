
safe-morton.o:	file format mach-o arm64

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
      24: aa000802     	orr	x2, x0, x0, lsl #2
      28: 9200e440     	and	x0, x2, #0x3333333333333333
      2c: aa000401     	orr	x1, x0, x0, lsl #1
      30: 9200f020     	and	x0, x1, #0x5555555555555555
      34: d360fc02     	lsr	x2, x0, #32
      38: 2a020400     	orr	w0, w0, w2, lsl #1
      3c: d65f03c0     	ret
