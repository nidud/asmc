option casemap:none, win64:auto

; v2.30 .return directive

T struct
  b    db ?
  w    dw ?
  d    dd ?
T ends

.code

bar proc
    ret
    endp

foo proc x:sdword
    ret
    endp

main proc

  local b:byte
  local w:word
  local s:sword
  local o:oword
  local h:real2
  local f:real4
  local d:real8
  local q:real16

    .return
    .return 0
    .return [rdx].T.b
    .return [rdx].T.w
    .return [rdx].T.d
    .return foo(bar())
    .return .if eax
    .return .if bar()
    .return foo(1) .if bar() > 3

    .return b ; eax - movzx
    .return w ; eax - movzx
    .return s ; eax - movsx
    .return o ; rdx:rax
    .return h ; ax
    .return f ; xmm0 - movss
    .return d ; xmm0 - movsd
    .return q ; xmm0 - movaps

    ; v2.30.24 - return address

    .return(&b) ; rax - lea
    .return &b

    ; v2.31.24 .return float

    .return real2  ( 1.0 )
    .return real4  ( 1.0 )
    .return real8  ( 1.0 )
    .return real10 ( 1.0 )
    .return real16 ( 1.0 )

    .return 3C00r
    .return 3F800000r
    .return 3FF0000000000000r
    .return 3FFF8000000000000000r
    .return 3FFF0000000000000000000000000000r

    .return real2  ( 1.0 / 0.0 )
    .return real4  ( 1.0 / 0.0 )
    .return real8  ( 1.0 / 0.0 )
    .return real10 ( 1.0 / 0.0 )
    .return real16 ( 1.0 / 0.0 )

    .return 3C00r / 0.0
    .return 3C00r / 0000r
    .return 3F800000r / 0.0
    .return 3FF0000000000000r / 0.0
    .return 3FFF8000000000000000r / 0.0
    .return 3FFF0000000000000000000000000000r / 0.0

    ; 2.31.32: vector

    ; assign vector(16)

    movaps xmm0,{ 1.0 }
    movapd xmm0,{ 1.0, 2.0 }
    movaps xmm0,{ 1.0, 2.0, 3.0, 4.0 }
    movaps xmm0,{ 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0 }

    movdqa xmm0,{ 1 }
    movapd xmm0,{ 1, 2 }
    movups xmm0,{ 1, 2, 3, 4 }
    movaps xmm0,{ 1, 2, 3, 4, 5, 6, 7, 8 }
    movupd xmm0,{ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16 }

    ; use vector(16)

    divpd xmm0,{ 1.0 }
    addpd xmm0,{ 1.0, 2.0 }
    xorpd xmm0,{ 1.0, 2.0, 3.0, 4.0 }
    mulpd xmm0,{ 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0 }

    divps xmm0,{ 1 }
    addps xmm0,{ 1, 2 }
    xorps xmm0,{ 1, 2, 3, 4 }
    mulps xmm0,{ 1, 2, 3, 4, 5, 6, 7, 8 }
    subps xmm0,{ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16 }

    ; return vector(16)

    .return { 1.0 }
    .return { 1.0, 2.0 }
    .return { 1.0, 2.0, 3.0, 4.0 }
    .return { 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0 }

    .return { 1 }
    .return { 1, 2 }
    .return { 1, 2, 3, 4 }
    .return { 1, 2, 3, 4, 5, 6, 7, 8 }
    .return { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16 }

    ret
    endp

    end
