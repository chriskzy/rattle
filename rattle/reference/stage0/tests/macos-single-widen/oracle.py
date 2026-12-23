# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Independent exact integer widening of non-NaN binary32 payloads."""
def widen(u):
    sign=(u&0x80000000)<<32
    exponent=(u>>23)&255
    fraction=u&0x7fffff
    if exponent==255:
        assert fraction==0
        return sign|0x7ff0000000000000
    if exponent:
        return sign|((exponent+896)<<52)|(fraction<<29)
    if not fraction:
        return sign
    msb=fraction.bit_length()-1
    return sign|((msb+874)<<52)|((fraction^(1<<msb))<<(52-msb))

a=b=0
state=0x32715467
for _ in range(131072):
    x=state
    if x&0x7f800000==0x7f800000:
        x^=0x00800000
    y=state&0x807fffff
    a=(a+widen(x))&0xffffffffffffffff
    b=(b+widen(y))&0xffffffffffffffff
    state=(state+0x9e3779b9)&0xffffffff
assert (a,b)==(0x566b651620000000,0x821cbce180000000),(a,b)
print("Independent integer IEEE reference checksums verified for non-NaN and subnormal-only sequences.")
