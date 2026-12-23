; X64-BIN-RDPID.ASM--
;
; From GAS: rdpid-intel.d
;
T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.code
 T<rdpid eax>,  <0xf3, 0x0f, 0xc7, 0xf8>
 T<rdpid ecx>,  <0xf3, 0x0f, 0xc7, 0xf9>
end
