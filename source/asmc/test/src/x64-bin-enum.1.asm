;
; v2.30.20 - .enum
;
option casemap:none

.enum
    y,
    n

.enum C {
    a,
    b
    }

.enum Day {
    Sat=1, Sun, Mon, Tue, Wed, Thu, Fri }

.enum { a, b }
.enum x : byte { A=5, B }

T macro inst, binary
 ifdef BIN
  db binary
 else
  inst
 endif
 endm
.code
 T<mov al,y>,   <0xb0, 0x00>
 T<mov al,n>,   <0xb0, 0x01>
 T<mov al,a>,   <0xb0, 0x00>
 T<mov al,b>,   <0xb0, 0x01>
 T<mov al,Sat>, <0xb0, 0x01>
 T<mov al,Sun>, <0xb0, 0x02>
 T<mov al,Mon>, <0xb0, 0x03>
 T<mov al,Tue>, <0xb0, 0x04>
 T<mov al,Wed>, <0xb0, 0x05>
 T<mov al,Thu>, <0xb0, 0x06>
 T<mov al,Fri>, <0xb0, 0x07>
 T<mov al,A>,   <0xb0, 0x05>
 T<mov al,B>,   <0xb0, 0x06>
end
