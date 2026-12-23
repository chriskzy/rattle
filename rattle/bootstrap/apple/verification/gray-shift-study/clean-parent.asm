
clean-parent.o:	file format mach-o arm64

Disassembly of section __TEXT,__text:

0000000000000000 <ltmp0>:
       0: 53017c02     	lsr	w2, w0, #1
       4: 4a020001     	eor	w1, w0, w2
       8: 53027c20     	lsr	w0, w1, #2
       c: 4a000022     	eor	w2, w1, w0
      10: 53047c40     	lsr	w0, w2, #4
      14: 4a000041     	eor	w1, w2, w0
      18: 53087c20     	lsr	w0, w1, #8
      1c: 4a000022     	eor	w2, w1, w0
      20: 53107c40     	lsr	w0, w2, #16
      24: 4a000041     	eor	w1, w2, w0
      28: 2a0103e0     	mov	w0, w1
      2c: d65f03c0     	ret
