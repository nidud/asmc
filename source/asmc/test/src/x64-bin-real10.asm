option win64:3

; 2.32.32 - REAL10

.code

foo proc r1:real10, r2:real10, r3:real10
    lea rax,r1
    lea rax,r2
    lea rax,r3
    ret
    endp

; 2.32.33 - REAL10

bar proc a:real10
  local r:real10
    foo(a, r, 3.0)
    ret
    endp

    end
