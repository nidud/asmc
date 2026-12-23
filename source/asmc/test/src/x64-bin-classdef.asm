;
; v2.27 - added .CLASS <Name> [args]
;
option win64:2

.class Class

; 00 lpVtbl ptr ClassVtbl ?

    base    db ?
    Method1 proc local

; 00  -- lpVtbl[0]

    Release proc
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
 T<[rcx].Method1()>,    <0xff, 0x51, 0x10>
 T<[rcx].Method2(rdx)>, <0x48, 0x8b, 0x01, 0xff, 0x50, 0x08>
 T<[rcx].Release()>,    <0x48, 0x8b, 0x01, 0xff, 0x10>
 T<ret>,                <0xc9>
 T<endp>,               <0xc3>
end
