
;--- 64-bit forward reference
;--- didn't work before v2.05 because the assembler
;--- assumed a 8-byte constant, which isn't an acceptable
;--- operand for CMP.

T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.code
 T<cmp rax, [m64]>, <0x48, 0x3b, 0x05, 0x00, 0x00, 0x00, 0x00>
 T<m64 dq 0>,       <0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00>
end
