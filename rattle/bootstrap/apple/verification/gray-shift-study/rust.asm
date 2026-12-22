	.build_version macos, 11, 0
	.section	__TEXT,__text,regular,pure_instructions
	.globl	_gray_fast
	.p2align	2
_gray_fast:
	.cfi_startproc
	eor	w8, w0, w0, lsr #1
	eor	w8, w8, w8, lsr #2
	eor	w8, w8, w8, lsr #4
	eor	w8, w8, w8, lsr #8
	eor	w0, w8, w8, lsr #16
	ret
	.cfi_endproc

	.section	__TEXT,__literal16,16byte_literals
	.p2align	4, 0x0
lCPI1_0:
	.long	4294967283
	.long	4294967282
	.long	4294967281
	.long	4294967280
lCPI1_1:
	.long	4294967291
	.long	4294967290
	.long	4294967289
	.long	4294967288
lCPI1_2:
	.long	4294967295
	.long	4294967294
	.long	4294967293
	.long	4294967292
lCPI1_3:
	.long	4294967287
	.long	4294967286
	.long	4294967285
	.long	4294967284
lCPI1_4:
	.long	4294967275
	.long	4294967274
	.long	4294967273
	.long	4294967272
lCPI1_5:
	.long	4294967279
	.long	4294967278
	.long	4294967277
	.long	4294967276
lCPI1_6:
	.long	4294967271
	.long	4294967270
	.long	4294967269
	.long	4294967268
	.section	__TEXT,__text,regular,pure_instructions
	.globl	_gray_fixed
	.p2align	2
_gray_fixed:
	.cfi_startproc
Lloh0:
	adrp	x8, lCPI1_0@PAGE
Lloh1:
	ldr	q0, [x8, lCPI1_0@PAGEOFF]
	dup.4s	v1, w0
	ushl.4s	v0, v1, v0
Lloh2:
	adrp	x8, lCPI1_1@PAGE
Lloh3:
	ldr	q2, [x8, lCPI1_1@PAGEOFF]
	ushl.4s	v2, v1, v2
Lloh4:
	adrp	x8, lCPI1_2@PAGE
Lloh5:
	ldr	q3, [x8, lCPI1_2@PAGEOFF]
	ushl.4s	v3, v1, v3
Lloh6:
	adrp	x8, lCPI1_3@PAGE
Lloh7:
	ldr	q4, [x8, lCPI1_3@PAGEOFF]
	ushl.4s	v4, v1, v4
Lloh8:
	adrp	x8, lCPI1_4@PAGE
Lloh9:
	ldr	q5, [x8, lCPI1_4@PAGEOFF]
	ushl.4s	v5, v1, v5
Lloh10:
	adrp	x8, lCPI1_5@PAGE
Lloh11:
	ldr	q6, [x8, lCPI1_5@PAGEOFF]
	ushl.4s	v6, v1, v6
Lloh12:
	adrp	x8, lCPI1_6@PAGE
Lloh13:
	ldr	q7, [x8, lCPI1_6@PAGEOFF]
	ushl.4s	v1, v1, v7
	lsr	w8, w0, #30
	eor.16b	v1, v4, v1
	eor.16b	v3, v3, v6
	eor3.16b	v0, v2, v5, v0
	eor3.16b	v0, v3, v1, v0
	ext.16b	v1, v0, v0, #8
	eor.8b	v0, v0, v1
	fmov	x9, d0
	lsr	x10, x9, #32
	eor	w9, w9, w10
	eor	w9, w9, w0, lsr #29
	eor	w8, w8, w0, lsr #31
	eor	w8, w8, w0
	eor	w0, w9, w8
	ret
	.loh AdrpLdr	Lloh12, Lloh13
	.loh AdrpAdrp	Lloh10, Lloh12
	.loh AdrpLdr	Lloh10, Lloh11
	.loh AdrpAdrp	Lloh8, Lloh10
	.loh AdrpLdr	Lloh8, Lloh9
	.loh AdrpAdrp	Lloh6, Lloh8
	.loh AdrpLdr	Lloh6, Lloh7
	.loh AdrpAdrp	Lloh4, Lloh6
	.loh AdrpLdr	Lloh4, Lloh5
	.loh AdrpAdrp	Lloh2, Lloh4
	.loh AdrpLdr	Lloh2, Lloh3
	.loh AdrpAdrp	Lloh0, Lloh2
	.loh AdrpLdr	Lloh0, Lloh1
	.cfi_endproc

	.globl	_gray_loop
	.p2align	2
_gray_loop:
	.cfi_startproc
	mov	w8, #0
	cbz	w0, LBB2_2
LBB2_1:
	eor	w8, w0, w8
	cmp	w0, #2
	lsr	w0, w0, #1
	b.hs	LBB2_1
LBB2_2:
	mov	x0, x8
	ret
	.cfi_endproc

	.globl	_gray_pmull
	.p2align	2
_gray_pmull:
	.cfi_startproc
	mov	w8, w0
	mov	w9, #-1
	fmov	d0, x9
	fmov	d1, x8
	pmull.1q	v0, v1, v0
	fmov	x8, d0
	lsr	x0, x8, #31
	ret
	.cfi_endproc

.subsections_via_symbols
