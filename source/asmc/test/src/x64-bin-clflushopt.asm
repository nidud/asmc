; X64-BIN-CLFLUSHOPT.ASM--
;
; From GAS: clflushopt-intel.d
;
T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.code
 T<clflushopt BYTE PTR [rcx]>,                  <0x66, 0x0f, 0xae, 0x39>
 T<clflushopt BYTE PTR [rsp+rsi*8-0x1e240]>,    <0x66, 0x0f, 0xae, 0xbc, 0xf4, 0xc0, 0x1d, 0xfe, 0xff>
end
