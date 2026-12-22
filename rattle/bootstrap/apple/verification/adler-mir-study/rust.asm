0000000000000310 <_adler_block>:
     310: 34000143     	cbz	w3, 0x338 <_adler_block+0x28>
     314: 528cc1a8     	mov	w8, #0x660d             ; =26125
     318: 72a00328     	movk	w8, #0x19, lsl #16
     31c: 529e6be9     	mov	w9, #0xf35f             ; =62303
     320: 72a78dc9     	movk	w9, #0x3c6e, lsl #16
     324: 1b082400     	madd	w0, w0, w8, w9
     328: 0b406021     	add	w1, w1, w0, lsr #24
     32c: 0b020022     	add	w2, w1, w2
     330: 71000463     	subs	w3, w3, #0x1
     334: 54ffff81     	b.ne	0x324 <_adler_block+0x14>
     338: aa0203e0     	mov	x0, x2
     33c: d65f03c0     	ret
