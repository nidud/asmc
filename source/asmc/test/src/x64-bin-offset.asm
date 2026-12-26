
;--- JWasm allows parts of a relocatable label to be pushed.

T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.data
 v1 dd -1
.code
 T<nop>,                            <0x90>
 T<nop>,                            <0x90>
 T<nop>,                            <0x90>
start:
 T<mov [v1], low32 start>,          <0xc7, 0x05, 0x33, 0x00, 0x00, 0x00, 0x03, 0x00, 0x00, 0x00>

 ; should push a dword with 32-bit fixup

 T<push low32 start>,               <0x68, 0x03, 0x00, 0x00, 0x00>

 ; creates 8-byte ADDR64 fixup, 8 byte immediate

 T<mov rax, offset start>,          <0x48, 0xb8, 0x03, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00>

 ; creates 4-byte ADDR32 fixup, 8 byte immediate

 T<mov rax, LOW32 start>,           <0x48, 0xb8, 0x03, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00>

 ; creates 4-byte ADDR32 fixup, 4 byte (signed) immediate

 T<mov rax, dword ptr LOW32 start>, <0x48, 0xc7, 0xc0, 0x03, 0x00, 0x00, 0x00>

 ; v2.28: negative offset extended to 64-bit

 T<foo proc>,                       <0x55, 0x48, 0x8b, 0xec>
 T<local b[512]:byte>,              <0x48, 0x81, 0xec, 0x00, 0x02, 0x00, 0x00>
 T<lea rax,b[512]>,                 <0x48, 0x8d, 0x45, 0x00>
 T<ret>,                            <0xc9>
 T<endp>,                           <0xc3>
end
