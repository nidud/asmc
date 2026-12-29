;--- dot operator with OPTION OLDSTRUCTS

.386
.model flat
 option oldstructs

 S1 struct
 f1 dd ?
 S1 ends

T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.code
 T<xxx S1 <>>,                  <0x00, 0x00, 0x00, 0x00>
 ;--- needs OPTION OLDSTRUCTS
 T<mov eax,[S1.f1].[eax]>,      <0x8b, 0x00>
 T<mov eax,[S1.f1].[eax+ecx]>,  <0x8b, 0x04, 0x08>
 T<mov eax,[S1.f1].[xxx]>,      <0xa1, 0x00, 0x00, 0x00, 0x00>
 T<mov eax,[xxx].[eax]>,        <0x8b, 0x80, 0x00, 0x00, 0x00, 0x00>
 T<mov eax,[eax].[xxx]>,        <0x8b, 0x80, 0x00, 0x00, 0x00, 0x00>
 T<mov eax,[eax].DWORD>,        <0x8b, 0x40, 0x04>
 T<mov eax,[eax].4>,            <0x8b, 0x40, 0x04>
 T<mov eax,[4].[eax]>,          <0x8b, 0x40, 0x04>
end
