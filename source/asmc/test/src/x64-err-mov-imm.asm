
; v2.41.05: missing error for negative values
; - error message changed to 2084: constant value too large

.code
foo proc
  Local q:qword
    mov q,08000000000000000h ; error
    mov q,0FFFFFFFF00000000h ; error
    mov q,0FFFFFFFF00000001h ; error
    mov q,0FFFFFFFF7FFFFFFFh ; error
    mov q,0FFFFFFFF80000001h ; no error
    and eax,not 0FFFF0000h   ; no error (ml64 error)
    mov q,-4294967295        ; no error
    mov q,-2147483647        ; no error
    ret
    endp
    end

