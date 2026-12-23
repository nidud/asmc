; X64-BIN-PTWRITE.ASM--
;
; PTWRITE/CLFLUSH/CLFLUSHOPT
;
T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.code
 T<ptwrite DWORD PTR [rcx]>,        <0xf3, 0x0f, 0xae, 0x21>
 T<ptwrite ecx>,                    <0xf3, 0x0f, 0xae, 0xe1>
 T<ptwrite DWORD PTR [rbx+rdi]>,    <0xf3, 0x0f, 0xae, 0x24, 0x3b>
 T<clflush BYTE PTR [rax]>,         <0x0f, 0xae, 0x38>
 T<clflushopt BYTE PTR [rax]>,      <0x66, 0x0f, 0xae, 0x38>
end
