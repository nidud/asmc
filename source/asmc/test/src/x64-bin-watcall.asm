
; 2.32.60 WATCALL

.code

p0  proc watcall a1:dword, a2:dword, a3:dword, a4:dword
    mov edi,a1
    mov edi,a2
    mov edi,a3
    mov edi,a4
    ret
    endp
c0  proc watcall
    p0(eax,edx,ebx,ecx)
    p0(eax,eax,ebx,ecx)
    p0(1,2,3,4)
    ret
    endp

p1  proc watcall a1:qword, a2:qword
    ret
    endp
c1  proc
    p1(rax,rdx)
    p1(rax,rcx)
    p1(1,2)
    ret
    endp

p2  proc watcall a1:byte, a2:byte, a3:byte, a4:byte, a5:byte, a6:byte
    mov al,a1
    mov al,a2
    mov al,a3
    mov al,a4
    mov al,a5
    mov al,a6
    ret
    endp
c2  proc watcall
    p2(al,dl,bl,cl,1,2)
    p2(al,al,bl,cl,1,2)
    p2(0,0,0,0,5,6)
    ret
    endp

; 2.32.60 watcall( [reg] )

p3 proc watcall a64_l:dword, a64_h:dword, b64_l:dword, b64_h:dword
    ret
    endp
c3 proc
    p3(
        [rdi],     ; mov eax, edi      * --> [edi]
        [rdi+4],   ; mov edx, [edi+4H]
        [rsi],     ; mov ebx, esi      * --> [esi]
        [rsi+4]    ; mov ecx, [esi+4H]
       )
    ret
    endp

; 2.32.60 watcall -- extend byte/word to 32-bit

p4 proc watcall a:dword, b:dword, c:sdword, d:sdword
    ; allow byte/word args..
    ret
    endp
c4 proc watcall a:byte, b:sbyte, c:word, d:sword
 local e:byte, f:sbyte, g:word, h:sword
    p4( a, b, c, d )
    p4( e, f, g, h )
    ret
    endp
c5 proc
    c4( al, al, dx, dx )     ; extend to 32-bit
    c4( eax, edx, ebx, ecx ) ; nothing done..
    ret
    endp

    end
