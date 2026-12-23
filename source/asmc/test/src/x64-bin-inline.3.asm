; v2.31.24 :vararg {

option casemap:none, win64:auto

w64 proto fastcall :vararg { exitm<> }
sys proto syscall  :vararg { exitm<> }

T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.code
 T<main proc>,                                  <0x48>
 T<w64 ( rcx, rdx, r8, r9)>,                    <0x83>
 T<sys ( rdi, rsi, rdx, rcx, r8, r9 )>,         <0xec>
 T<sys ( xmm0, xmm1, xmm2, xmm3, xmm4, xmm5 )>, <0x38>
 T<w64 ( xmm0, xmm1, xmm2, xmm3 )>,             <0x48>
 T<w64 ( 1.0, 2.0, 3.0, 4.0, 5.0 )>,            <0x83>
 T<sys ( 1.0, 2.0, 3.0, 4.0, 5.0 )>,            <0xc4>
 T<ret>,                                        <0x38>
 T<endp>,                                       <0xc3>
end
