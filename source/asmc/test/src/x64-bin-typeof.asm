; v2.31.32: TYPEOF(addr p)

option casemap:none, win64:auto

T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.code
 T<main proc>,              <0x55, 0x48, 0x8b, 0xec>
 T<local a:byte>,           <0x48, 0x83, 0xec, 0x30>
 T<mov eax,TYPEOF(a)>,      <0xb8, 0x01, 0x00, 0x00, 0x00>
 T<mov eax,TYPEOF(addr a)>, <0xb8, 0x08, 0x00, 0x00, 0x00>
 T<ret>,                    <0xc9>
 T<endp>,                   <0xc3>
end
