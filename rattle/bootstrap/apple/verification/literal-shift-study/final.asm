
/tmp/rattled-literal-shifts.Psyr9l/final.o:	file format mach-o arm64

Disassembly of section __TEXT,__text:

0000000000000000 <ltmp0>:
       0: 53196000     	lsl	w0, w0, #7
       4: d65f03c0     	ret

0000000000000008 <_r32>:
       8: 530d7c00     	lsr	w0, w0, #13
       c: d65f03c0     	ret

0000000000000010 <_l64>:
      10: d36fb800     	lsl	x0, x0, #17
      14: d65f03c0     	ret

0000000000000018 <_r64>:
      18: d35bfc00     	lsr	x0, x0, #27
      1c: d65f03c0     	ret

0000000000000020 <_wrapped32>:
      20: 531b6800     	lsl	w0, w0, #5
      24: d65f03c0     	ret

0000000000000028 <_wrapped64>:
      28: d363fc00     	lsr	x0, x0, #35
      2c: d65f03c0     	ret
