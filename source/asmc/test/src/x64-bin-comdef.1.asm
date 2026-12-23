;
; v2.27 - added .COMDEF <Name>
;
option win64:2
PVOID typedef ptr

.comdef Class
    Method1 proc :ptr
    Method2 proc :ptr
   .ends

T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.code
 assume rcx:ptr Class
 T<foo proc>,           <0x55, 0x48, 0x8b, 0xec>
 T<local p:ptr Class>,  <0x48, 0x83, 0xec, 0x30>
 T<[rcx].Method1(rdx)>, <0x48, 0x8b, 0x01, 0xff, 0x10>
 T<[rcx].Method2(rdx)>, <0x48, 0x8b, 0x01, 0xff, 0x50, 0x08>
 T<ret>,                <0xc9>
 T<endp>,               <0xc3>
end
