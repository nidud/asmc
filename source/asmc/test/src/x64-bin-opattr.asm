;--- 64-bit opattr specifics

T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.data
 T<dw opattr [rsp]>, <0x62, 0x00>
 T<dw opattr [rbp]>, <0x62, 0x00>
 T<dw opattr [esp]>, <0x62, 0x00>
 T<dw opattr [ebp]>, <0x62, 0x00>
 T<dw opattr [sp]>,  <0x00, 0x00>
 T<dw opattr [bp]>,  <0x62, 0x00> ; ml64 returns 0, jwasm returns 62h
.code
;--- v2.11: TYPE had a problem if type coercion was active and a
;--- unary operator was used.
start:
 T<dw TYPEOF QWORD PTR offset start>,  <0x08, 0x00>
 T<dw TYPEOF QWORD PTR LOW32 start>,   <0x08, 0x00>
 T<dw TYPEOF QWORD PTR LOWWORD start>, <0x08, 0x00>
 T<dw TYPEOF QWORD PTR LOWBYTE start>, <0x08, 0x00>
end
