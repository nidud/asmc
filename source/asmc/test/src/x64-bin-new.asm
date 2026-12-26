option casemap:none, win64:auto

.class T
.ends
.class M
.ends

undef M_M
M_M macro val
    nop
    endm

LARGE   struct
buf     dd 200 dup(?)
count   dd ?
LARGE   ends

RECT    struct
left    dd ?
top     dd ?
right   dd ?
bottom  dd ?
RECT    ends

RE      struct
rc      RECT <>
name    ptr sbyte ?
RE      ends

D3DMATRIX   STRUC
UNION
STRUC
_11         real4 ?
_12         real4 ?
_13         real4 ?
_14         real4 ?
_21         real4 ?
_22         real4 ?
_23         real4 ?
_24         real4 ?
_31         real4 ?
_32         real4 ?
_33         real4 ?
_34         real4 ?
_41         real4 ?
_42         real4 ?
_43         real4 ?
_44         real4 ?
ENDS
m           real4 4 dup(?)
ENDS
D3DMATRIX   ENDS

POINT   struct
x       dd ?
y       dd ?
POINT   ends

S1  STRUC
m1  dw ?
m2  dd ?
S1  ENDS

S2 STRUC
o  oword ?
f  real4 ?
d  real8 ?
l  real10 ?
q  real16 ?
S2 ENDS

.code

T::T proc x:word
    mov rax,this
    mov ax,x
    ret
    endp

foo proc a:ptr sbyte, b:dword
    ret
    endp

f2 proc
    ret
    endp

main proc

    ; v2.30 - .NEW directive

    .new T(0)
    .new M()
    .new p:ptr T(2)

    ; v2.32.22

    .new s[8]:ptr = { 0 }
    .new l1:LARGE = { 0 }
    .new l2:LARGE = { { 10,,12 }, 1 }
    .new r1:RECT  = { 0 }
    .new r2:RECT  = { 1 , , 3, 4 }
    .new re:RE    = { { 1 , 2 , 3, ebx }, "string" }

    .new matrix:D3DMATRIX = {{{
        1.0, 0.0, 0.0, 0.0,
        0.0, 1.0, 0.0, 0.0,
        0.0, 0.0, 1.0, 0.0,
        0.0, 0.0, 0.0, 1.0
        }}}

    ; 2.32.24

    .new point[2]:POINT = { { 1, 2 }, { 3, 4 } }

    ; 2.32.25

    .new string:ptr sbyte = "string"
    .new s1:S1 = {
        foo( "string", 1 ),
        foo( string, 2 )
        }

    ; 2.32.38 - Assign const value > 4

    .new as2:S2 = { 0, 0.0, 0.0, 0.0, 0.0 }
    .new bs2:S2 = { 16, 4.0, 8.0, 10.0, 16.0 }

    ; 2.33.04 - Assign const value to qword > 32-bit

    .new a3:qword = -1
    .new b3:qword = 0x40000000
    .new q3:qword = 0x4000000000000000

    ; 2.33.14 - Assign float value to qword

    .new a4:real8 = -1
    .new b4:real8 = 2.0 / 2.0
    .new q4:qword = -1.0

    ; 2.33.52 - Assign qfloat/ldouble value

    .new a5:real16 = xmm0
    .new b5:real16 = 16.0 / 2.0
    .new c5:real10 = 10.0 / 2.0

    ; 2.37.21 - Assign array

    .new a6[3]:real4  = { 1.0,  f2(), f2() }
    .new b6[3]:real8  = { f2(), f2(), f2() }
    .new c6[3]:real16 = { f2(), f2(), f2() }
    .new q6[3]:qword  = { f2(), f2(), f2() }

    ret
    endp

    end
