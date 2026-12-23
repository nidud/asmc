
; v2.27 - .if[d|w|b] ( foo() & imm ) -- test rax,imm --> test eax,emm

foo proto {}

T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.code
 T<bar proc>,       <0xa9>
 T<.ifd foo() & 1>, <0x01, 0x00, 0x00, 0x00>
 T<.endif>,         <0x74, 0x00>
 T<.ifw foo() & 1>, <0x66, 0xa9, 0x01, 0x00>
 T<.endif>,         <0x74, 0x00>
 T<.ifb foo() & 1>, <0xa8, 0x01>
 T<.endif>,         <0x74>
 T<ret>,            <0x00>
 T<endp>,           <0xc3>
end
