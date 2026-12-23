; X64-BIN-SHA512.ASM--
;
; From GAS: sha512-intel.d
;
T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.code
 T<vsha512msg1 ymm6,xmm5>,          <0xc4, 0xe2, 0x7f, 0xcc, 0xf5>
 T<vsha512msg2 ymm6,ymm5>,          <0xc4, 0xe2, 0x7f, 0xcd, 0xf5>
 T<vsha512rnds2 ymm6,ymm5,xmm4>,    <0xc4, 0xe2, 0x57, 0xcb, 0xf4>
end
