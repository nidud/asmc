; v2.31.18 :ABS

option casemap:none, win64:auto

foo proto :ptr, :abs, :real4

foo macro  a, b, c ; cx, dl, xmm2
    mov rax,a
    mov al,b+2
    exitm<movss xmm0,c>
    endm

T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
ifdef BIN
.const
 dd 0x40400000
endif
.code
 T<main proc>,          <0xf3, 0x0f, 0x10, 0x15, 0x18, 0x00, 0x00, 0x00>
 T<foo(&[rdx],2,3.0)>,  <0x48, 0x8d, 0x0a, 0x48, 0x8b, 0xc1, 0xb0, 0x04, 0xf3, 0x0f, 0x10>
 T<ret>,                <0xc2>
 T<endp>,               <0xc3>
end
