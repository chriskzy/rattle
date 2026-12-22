0000000000000340 <_adler_group>:
     340: 529e6be8     	mov	w8, #0xf35f             ; =62303
     344: 72a78dc8     	movk	w8, #0x3c6e, lsl #16
     348: 528cc1a9     	mov	w9, #0x660d             ; =26125
     34c: 72a00329     	movk	w9, #0x19, lsl #16
     350: 7100107f     	cmp	w3, #0x4
     354: 54000403     	b.lo	0x3d4 <_adler_group+0x94>
     358: 528b952a     	mov	w10, #0x5ca9            ; =23721
     35c: 72a2e70a     	movk	w10, #0x1738, lsl #16
     360: 5285264b     	mov	w11, #0x2932            ; =10546
     364: 72a8ea0b     	movk	w11, #0x4750, lsl #16
     368: 528152ac     	mov	w12, #0xa95             ; =2709
     36c: 72b5e92c     	movk	w12, #0xaf49, lsl #16
     370: 529edd2d     	mov	w13, #0xf6e9            ; =63209
     374: 72ba398d     	movk	w13, #0xd1cc, lsl #16
     378: 529cf22e     	mov	w14, #0xe791            ; =59281
     37c: 72a12f2e     	movk	w14, #0x979, lsl #16
     380: 528a668f     	mov	w15, #0x5334            ; =21300
     384: 72b55f2f     	movk	w15, #0xaaf9, lsl #16
     388: 1b092010     	madd	w16, w0, w9, w8
     38c: 1b0a2c11     	madd	w17, w0, w10, w11
     390: 53187e31     	lsr	w17, w17, #24
     394: 1b0c3404     	madd	w4, w0, w12, w13
     398: 53187c84     	lsr	w4, w4, #24
     39c: 1b0e3c00     	madd	w0, w0, w14, w15
     3a0: 53187c05     	lsr	w5, w0, #24
     3a4: 0b110626     	add	w6, w17, w17, lsl #1
     3a8: 0b506030     	add	w16, w1, w16, lsr #24
     3ac: 0b0200a1     	add	w1, w5, w2
     3b0: 0b060021     	add	w1, w1, w6
     3b4: 0b040421     	add	w1, w1, w4, lsl #1
     3b8: 0b100822     	add	w2, w1, w16, lsl #2
     3bc: 0b110210     	add	w16, w16, w17
     3c0: 0b050091     	add	w17, w4, w5
     3c4: 0b110201     	add	w1, w16, w17
     3c8: 51001063     	sub	w3, w3, #0x4
     3cc: 71000c7f     	cmp	w3, #0x3
     3d0: 54fffdc8     	b.hi	0x388 <_adler_group+0x48>
     3d4: 340001c3     	cbz	w3, 0x40c <_adler_group+0xcc>
     3d8: 1b09200a     	madd	w10, w0, w9, w8
     3dc: 0b4a602b     	add	w11, w1, w10, lsr #24
     3e0: 0b020162     	add	w2, w11, w2
     3e4: 7100047f     	cmp	w3, #0x1
     3e8: 54000120     	b.eq	0x40c <_adler_group+0xcc>
     3ec: 1b09214a     	madd	w10, w10, w9, w8
     3f0: 0b4a616b     	add	w11, w11, w10, lsr #24
     3f4: 0b020162     	add	w2, w11, w2
     3f8: 7100087f     	cmp	w3, #0x2
     3fc: 54000080     	b.eq	0x40c <_adler_group+0xcc>
     400: 1b092148     	madd	w8, w10, w9, w8
