
; -- additional handling for RECORD and Embedded C-Record

option casemap:none, fieldalign:8

M record \
     _e: 16 = 1,
     _d:  8 = 1,
     _c:  4 = 1,
     _b:  3 = 1,
     _a:  1 = 1

.template R
    record
     a  dd :  1 = 1 ?
     b  dd :  3 = 1 ?
     c  dd :  4 = 1 ?
     d  dd :  8 = 1 ?
     e  dd : 16 = 1 ?
    ends
   .ends

   .code
    mov eax,M {}
    mov eax,R {}
    mov eax,R <>
    mov eax,M   { 4, 3, 1, 1, 1 }
    mov eax,R { { 1, 1, 1, 3, 4 } }
    mov eax,R < < 1, 1, 1, 3, 4 > >

    end
