T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.code
 T<add rax,low32 v1>, <0x48, 0x05, 0x06, 0x00, 0x00, 0x00>
 v1 db 0
end
