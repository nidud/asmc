T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.code

 define B <byte ptr>
 define W <word ptr>
 define D <dword ptr>
 define Q <qword ptr>

 T<movsb>,              <0xa4>
 T<movsb B[edi],[esi]>, <0x67, 0xa4>
 T<movsb B[rdi],[rsi]>, <0xa4>
 T<movsw>,              <0x66, 0xa5>
 T<movsd>,              <0xa5>
 T<movsq Q[edi],[esi]>, <0x67, 0x48, 0xa5>
 T<movsq Q[rdi],[rsi]>, <0x48, 0xa5>
 T<movs B[edi],[esi]>,  <0x67, 0xa4>
 T<movs B[rdi],[rsi]>,  <0xa4>
 T<movs m08, m08>,      <0xa4>
 T<movs m16, m16>,      <0x66, 0xa5>
 T<movs m64, m64>,      <0x48, 0xa5>

 T<stosb>,              <0xaa>
 T<stosb B[edi]>,       <0x67, 0xaa>
 T<stosb B[rdi]>,       <0xaa>
 T<stosw>,              <0x66, 0xab>
 T<stosd>,              <0xab>
 T<stosq>,              <0x48, 0xab>
 T<stos B[edi]>,        <0x67, 0xaa>
 T<stos B[rdi]>,        <0xaa>
 T<stos m08>,           <0xaa>
 T<stos m16>,           <0x66, 0xab>
 T<stos m64>,           <0x48, 0xab>

 T<ins B[edi],dx>,      <0x67, 0x6c>
 T<ins W[edi],dx>,      <0x67, 0x66, 0x6d>
 T<ins D[edi],dx>,      <0x67, 0x6d>
 T<ins B[rdi],dx>,      <0x6c>
 T<ins W[rdi],dx>,      <0x66, 0x6d>
 T<ins D[rdi],dx>,      <0x6d>
 T<ins m08,dx>,         <0x6c>
 T<ins m16,dx>,         <0x66, 0x6d>
 T<ins m32,dx>,         <0x6d>

 T<insb>,               <0x6c>
 T<insw>,               <0x66, 0x6d>
 T<insd>,               <0x6d>
 T<insb [edi],dx>,      <0x67, 0x6c>
 T<insw [edi],dx>,      <0x67, 0x66, 0x6d>
 T<insd [edi],dx>,      <0x67, 0x6d>
 T<insb [rdi],dx>,      <0x6c>
 T<insw [rdi],dx>,      <0x66, 0x6d>
 T<insd [rdi],dx>,      <0x6d>

 T<outs dx,B[esi]>,     <0x67, 0x6e>
 T<outs dx,W[esi]>,     <0x67, 0x66, 0x6f>
 T<outs dx,D[esi]>,     <0x67, 0x6f>
 T<outs dx,B[rsi]>,     <0x6e>
 T<outs dx,W[rsi]>,     <0x66, 0x6f>
 T<outs dx,D[rsi]>,     <0x6f>
 T<outs dx,m08>,        <0x6e>
 T<outs dx,m16>,        <0x66, 0x6f>
 T<outs dx,m32>,        <0x6f>

 T<outsb>,              <0x6e>
 T<outsw>,              <0x66, 0x6f>
 T<outsd>,              <0x6f>
 T<outsb dx,[esi]>,     <0x67, 0x6e>
 T<outsw dx,[esi]>,     <0x67, 0x66, 0x6f>
 T<outsd dx,[esi]>,     <0x67, 0x6f>
 T<outsb dx,[rsi]>,     <0x6e>
 T<outsw dx,[rsi]>,     <0x66, 0x6f>
 T<outsd dx,[rsi]>,     <0x6f>

 T<outsb dx,[esi]>,     <0x67, 0x6e>
 T<outsw dx,[esi]>,     <0x67, 0x66, 0x6f>
 T<outsd dx,[esi]>,     <0x67, 0x6f>
 T<outsb dx,[rsi]>,     <0x6e>
 T<outsw dx,[rsi]>,     <0x66, 0x6f>
 T<outsd dx,[rsi]>,     <0x6f>

 m08 label byte
 m16 label word
 m32 label dword
 m64 label qword
end
