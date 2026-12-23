.text
.p2align 2
.globl _load8
_load8:
.long 0x8dffc00
ret
.globl _store8
_store8:
.long 0x89ffc01
ret
.globl _cas8
_cas8:
.long 0x8e1fc02
mov w0, w1
ret
.globl _add8
_add8:
.long 0x38e10002
mov w0, w2
ret
.globl _swap8
_swap8:
.long 0x38e18002
mov w0, w2
ret
.globl _load16
_load16:
.long 0x48dffc00
ret
.globl _store16
_store16:
.long 0x489ffc01
ret
.globl _cas16
_cas16:
.long 0x48e1fc02
mov w0, w1
ret
.globl _add16
_add16:
.long 0x78e10002
mov w0, w2
ret
.globl _swap16
_swap16:
.long 0x78e18002
mov w0, w2
ret
.globl _load32
_load32:
.long 0x88dffc00
ret
.globl _store32
_store32:
.long 0x889ffc01
ret
.globl _cas32
_cas32:
.long 0x88e1fc02
mov w0, w1
ret
.globl _add32
_add32:
.long 0xb8e10002
mov w0, w2
ret
.globl _swap32
_swap32:
.long 0xb8e18002
mov w0, w2
ret
.globl _load64
_load64:
.long 0xc8dffc00
ret
.globl _store64
_store64:
.long 0xc89ffc01
ret
.globl _cas64
_cas64:
.long 0xc8e1fc02
mov x0, x1
ret
.globl _add64
_add64:
.long 0xf8e10002
mov x0, x2
ret
.globl _swap64
_swap64:
.long 0xf8e18002
mov x0, x2
ret
