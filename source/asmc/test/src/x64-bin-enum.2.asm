
; v2.33.56 - .enum { a = '}', b = '{' }

option casemap:none

.enum { a = '}', b = '{' }

T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.code
 T<mov al,a>, <0xb0, 0x7d>
 T<mov al,b>, <0xb0, 0x7b>
end
