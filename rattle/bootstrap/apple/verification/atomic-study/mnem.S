.text
.p2align 2
.globl _load8
_load8:
ldarb w0, [x0]
ret
.globl _store8
_store8:
stlrb w1, [x0]
ret
.globl _cas8
_cas8:
casalb w1, w2, [x0]
mov w0, w1
ret
.globl _add8
_add8:
ldaddalb w1, w2, [x0]
mov w0, w2
ret
.globl _swap8
_swap8:
swpalb w1, w2, [x0]
mov w0, w2
ret
.globl _load16
_load16:
ldarh w0, [x0]
ret
.globl _store16
_store16:
stlrh w1, [x0]
ret
.globl _cas16
_cas16:
casalh w1, w2, [x0]
mov w0, w1
ret
.globl _add16
_add16:
ldaddalh w1, w2, [x0]
mov w0, w2
ret
.globl _swap16
_swap16:
swpalh w1, w2, [x0]
mov w0, w2
ret
.globl _load32
_load32:
ldar w0, [x0]
ret
.globl _store32
_store32:
stlr w1, [x0]
ret
.globl _cas32
_cas32:
casal w1, w2, [x0]
mov w0, w1
ret
.globl _add32
_add32:
ldaddal w1, w2, [x0]
mov w0, w2
ret
.globl _swap32
_swap32:
swpal w1, w2, [x0]
mov w0, w2
ret
.globl _load64
_load64:
ldar x0, [x0]
ret
.globl _store64
_store64:
stlr x1, [x0]
ret
.globl _cas64
_cas64:
casal x1, x2, [x0]
mov x0, x1
ret
.globl _add64
_add64:
ldaddal x1, x2, [x0]
mov x0, x2
ret
.globl _swap64
_swap64:
swpal x1, x2, [x0]
mov x0, x2
ret
