
; v2.32.19 - ptr type

option casemap:none, win64:auto

t typedef ptr real16

s1 struct
p1 ptr ?
p2 ptr 6+2 dup(?)
p3 ptr ptr ?
p4 ptr ptr 7 dup(?)
p5 ptr byte ?
p6 ptr byte 8 dup(?)
p7 ptr t ?
p8 ptr t 10 dup(?)
s1 ends

T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.code
 T<mov eax,sizeof(s1)>, <0xb8, 0x28, 0x01, 0x00, 0x00>
 T<ret>,                <0xc3>
end
