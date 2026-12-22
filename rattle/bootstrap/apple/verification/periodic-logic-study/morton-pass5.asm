
/tmp/rattled-rust-gap.hZ94uc/morton-pass5.o:	file format mach-o arm64

Disassembly of section __TEXT,__text:

0000000000000000 <ltmp0>:
       0: d3403c00     	ubfx	x0, x0, #0, #16
       4: d3403c21     	ubfx	x1, x1, #0, #16
       8: aa018001     	orr	x1, x0, x1, lsl #32
       c: aa012022     	orr	x2, x1, x1, lsl #8
      10: 92009c40     	and	x0, x2, #0xff00ff00ff00ff
      14: aa001002     	orr	x2, x0, x0, lsl #4
      18: 9200cc40     	and	x0, x2, #0xf0f0f0f0f0f0f0f
      1c: aa000802     	orr	x2, x0, x0, lsl #2
      20: 9200e440     	and	x0, x2, #0x3333333333333333
      24: aa000401     	orr	x1, x0, x0, lsl #1
      28: 9200f020     	and	x0, x1, #0x5555555555555555
      2c: d360fc02     	lsr	x2, x0, #32
      30: 2a020400     	orr	w0, w0, w2, lsl #1
      34: d65f03c0     	ret
