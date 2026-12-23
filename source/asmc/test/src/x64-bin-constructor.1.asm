; constructor

option casemap:none, win64:auto

.class C
    C proc :dword
   .ends

T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.data
 x C (4) dup(<>)
.code
 T<main proc>,              <0x48, 0x83, 0xec, 0x28>
 T<C(0)>,                   <0x33, 0xd2, 0x33, 0xc9, 0xe8, 0x05, 0x00, 0x00, 0x00>
 T<ret>,                    <0x48, 0x83>
 T<endp>,                   <0xc4>
 T<C::C proc val:dword>,    <0x28>
 T<ret>,                    <0xc3>
 T<endp>,                   <0xc3>
end
