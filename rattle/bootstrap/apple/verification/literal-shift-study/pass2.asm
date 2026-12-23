
/tmp/rattled-literal-shifts.Psyr9l/pass2.o:	file format mach-o arm64

Disassembly of section __TEXT,__text:

0000000000000000 <ltmp0>:
       0: 528000e1     	mov	w1, #0x7                ; =7
       4: 53196002     	lsl	w2, w0, #7
       8: 2a0203e0     	mov	w0, w2
       c: d65f03c0     	ret

0000000000000010 <_r32>:
      10: 528001a1     	mov	w1, #0xd                ; =13
      14: 530d7c02     	lsr	w2, w0, #13
      18: 2a0203e0     	mov	w0, w2
      1c: d65f03c0     	ret

0000000000000020 <_l64>:
      20: 52800221     	mov	w1, #0x11               ; =17
      24: d36fb802     	lsl	x2, x0, #17
      28: aa0203e0     	mov	x0, x2
      2c: d65f03c0     	ret

0000000000000030 <_r64>:
      30: 52800361     	mov	w1, #0x1b               ; =27
      34: d35bfc02     	lsr	x2, x0, #27
      38: aa0203e0     	mov	x0, x2
      3c: d65f03c0     	ret

0000000000000040 <_wrapped32>:
      40: 531b6800     	lsl	w0, w0, #5
      44: d65f03c0     	ret

0000000000000048 <_wrapped64>:
      48: d363fc00     	lsr	x0, x0, #35
      4c: d65f03c0     	ret
