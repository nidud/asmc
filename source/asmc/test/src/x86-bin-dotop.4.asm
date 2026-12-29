;--- the member part in a "dot"-expression may be enclosed in ()
;--- note: still won't work in v2.10

.386
.model flat

S1 STRUC
    DD ?
f1  DD ?
S1 ENDS

S2 STRUC
    DW ?
f2  DD ?
S2 ENDS

T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.code
 T<MOV [ebp].S1.f1,ESI>,        <0x89, 0x75, 0x04>
 T<MOV [ebp](S1.f1),ESI>,       <0x89, 0x75, 0x04>
 T<MOV [ebp][S1.f1],ESI>,       <0x89, 0x75, 0x04>
 T<MOV [ebp].S1.(f1),ESI>,      <0x89, 0x75, 0x04> ;jwasm 2.09: structure field expected
 T<MOV [ebp].S1.((f1)),ESI>,    <0x89, 0x75, 0x04> ;jwasm 2.09: structure field expected
 assume ebp:ptr S1
 T<MOV [ebp].f1,ESI>,           <0x89, 0x75, 0x04>
 T<MOV [ebp].(f1),ESI>,         <0x89, 0x75, 0x04> ;jwasm 2.09: structure field expected
 T<MOV [ebp].S1.f1,ESI>,        <0x89, 0x75, 0x04>
 T<MOV [ebp](S1.f1),ESI>,       <0x89, 0x75, 0x04> ;jwasm 2.09: operands must be same size
 T<MOV [ebp][S1.f1],ESI>,       <0x89, 0x75, 0x04> ;jwasm 2.09: operands must be same size
 T<MOV [ebp].S1.(f1),ESI>,      <0x89, 0x75, 0x04> ;jwasm 2.09: structure field expected
 assume ebp:ptr S1
 T<MOV [ebp](S2.f2),ESI>,       <0x89, 0x75, 0x02> ;jwasm: symbol not defined: S1.S2
 T<MOV [ebp][S2.f2],ESI>,       <0x89, 0x75, 0x02> ;jwasm 2.09: operands must be same size
 assume ebp:nothing
end
