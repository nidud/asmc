;--- regression in v2.07-2.08a
;--- with option oldstructs

.model small

option oldstructs

S1 struc
w1 dw ?
w2 dw ?
S1 ends

S2 struc
b1 db ?
b2 db ?
S2 ends

T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.code
 assume bx:ptr S1
 T<mov ax,[bx].w1>,         <0x8b, 0x07>
 T<mov al,[bx].S2.b2>,      <0x8a, 0x47, 0x01>
 T<mov al,[bx].w2.S2.b2>,   <0x8a, 0x47, 0x03>
end
