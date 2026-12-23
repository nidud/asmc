; X64-BIN-CLDEMOTE.ASM--
;
; From GAS: cldemote-intel.d
;
T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.code
 T<cldemote BYTE PTR [rcx]>,                <0x0f, 0x1c, 0x01>
 T<cldemote BYTE PTR [rsp+rsi*8-0x1e240]>,  <0x0f, 0x1c, 0x84, 0xf4, 0xc0, 0x1d, 0xfe, 0xff>
end
