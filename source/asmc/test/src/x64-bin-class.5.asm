
; 2.31.53 - inline resolved in first pass

.class Base
    Attribute proc
   .ends

.class Memory : public Base
    ;
    ; Memory_Attribute equ <Base_Attribute>
    ;
    .ends
T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.code
 T<Base::Attribute proc>,   <0x55, 0x48, 0x8b, 0xec>
 T<ret>,                    <0xc9>
 T<endp>,                   <0xc3>

 ; - error A2005: symbol redefinition : Memory_Attribute

 T<Memory::Attribute proc>, <0x55, 0x48, 0x8b, 0xec>
 T<ret>,                    <0xc9>
 T<endp>,                   <0xc3>
end
