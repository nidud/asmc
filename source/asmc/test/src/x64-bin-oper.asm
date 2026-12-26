;--- operators SIZE, TYPE
;--- for 64-bit NEAR/FAR

ifdef __ASMC__
option masm:on
endif

TN typedef near
TF typedef far

T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.code
 T<dw TN, SIZE TN, TYPE TN>, <0x08, 0xff, 0x08, 0xff, 0x08, 0xff>
 T<dw TF, SIZE TF, TYPE TF>, <0x0a, 0xff, 0x0a, 0xff, 0x0a, 0xff>
 v1 label near
 v2 label far
 T<dw SIZE v1, TYPE v1>, <0x08, 0xff, 0x08, 0xff>
 T<dw SIZE v2, TYPE v2>, <0x06, 0xff, 0x06, 0xff>
ifndef BIN
p1 proc
 local l1[2]:TN
 local l2[2]:TF
endif
 T<dw sizeof   l1>, <0x10, 0x00>
 T<dw lengthof l1>, <0x02, 0x00>
 T<dw SIZE     l1>, <0x08, 0x00>
 T<dw LENGTH   l1>, <0x01, 0x00>
 T<dw TYPE     l1>, <0x08, 0xFF>
 T<dw sizeof   l2>, <0x14, 0x00>
 T<dw lengthof l2>, <0x02, 0x00>
 T<dw SIZE     l2>, <0x0A, 0x00>
 T<dw LENGTH   l2>, <0x01, 0x00>
 T<dw TYPE     l2>, <0x06, 0xFF>
ifndef BIN
 endp
endif
end
