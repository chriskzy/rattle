
/tmp/rattled-literal-shifts.Psyr9l/base.o:	file format mach-o arm64

Disassembly of section __TEXT,__text:

0000000000000000 <ltmp0>:
       0: 528000e1     	mov	w1, #0x7                ; =7
       4: 2a0103e2     	mov	w2, w1
       8: 1ac22003     	lsl	w3, w0, w2
       c: 2a0303e0     	mov	w0, w3
      10: d65f03c0     	ret

0000000000000014 <_r32>:
      14: 528001a1     	mov	w1, #0xd                ; =13
      18: 2a0103e2     	mov	w2, w1
      1c: 1ac22403     	lsr	w3, w0, w2
      20: 2a0303e0     	mov	w0, w3
      24: d65f03c0     	ret

0000000000000028 <_l64>:
      28: 52800221     	mov	w1, #0x11               ; =17
      2c: 9ac12002     	lsl	x2, x0, x1
      30: aa0203e0     	mov	x0, x2
      34: d65f03c0     	ret

0000000000000038 <_r64>:
      38: 52800361     	mov	w1, #0x1b               ; =27
      3c: 9ac12402     	lsr	x2, x0, x1
      40: aa0203e0     	mov	x0, x2
      44: d65f03c0     	ret

0000000000000048 <_wrapped32>:
      48: 528004a1     	mov	w1, #0x25               ; =37
      4c: 1ac12002     	lsl	w2, w0, w1
      50: 2a0203e0     	mov	w0, w2
      54: d65f03c0     	ret

0000000000000058 <_wrapped64>:
      58: 52800c61     	mov	w1, #0x63               ; =99
      5c: 2a0103e2     	mov	w2, w1
      60: 9ac22403     	lsr	x3, x0, x2
      64: aa0303e0     	mov	x0, x3
      68: d65f03c0     	ret
