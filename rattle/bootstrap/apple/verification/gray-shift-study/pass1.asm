
pass1.o:	file format mach-o arm64

Disassembly of section __TEXT,__text:

0000000000000000 <ltmp0>:
       0: 4a400401     	eor	w1, w0, w0, lsr #1
       4: 4a410822     	eor	w2, w1, w1, lsr #2
       8: 4a421041     	eor	w1, w2, w2, lsr #4
       c: 4a412022     	eor	w2, w1, w1, lsr #8
      10: 4a424041     	eor	w1, w2, w2, lsr #16
      14: 2a0103e0     	mov	w0, w1
      18: d65f03c0     	ret
