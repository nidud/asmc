option dotname
option renamekeyword: <.else>=?else
option renamekeyword: <.endif>=?endif
option renamekeyword: <endif>=.endif
option renamekeyword: <else>=.else
define .ifdef <ifdef>
.text macro
 endm
.intel_syntax macro val
 endm
.code
include g.asm
end
