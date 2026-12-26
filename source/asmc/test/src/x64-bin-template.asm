
; v2.31.06 .template

option casemap:none, win64:auto

.template T1 syscall
    m_db    db ?
    m_dw    dw ?
    m_dd    dd ?
    m_dq    dq ?
    m_r4    real4 ?
    Clear   proc
    Init    proc :word, :byte, :real4, :qword, :dword
   .ends

T1_Clear macro this
    mov [this].T1.m_db,0
    mov [this].T1.m_dw,0
    mov [this].T1.m_dd,0
    mov [this].T1.m_dq,0
    exitm<mov [this].T1.m_r4,0.0>
    endm

T1_Init macro this, a, b, c, d, e ; rdi, si, dl, xmm0, rcx, r8d
    mov [this].T1.m_dw,a
    mov [this].T1.m_db,b
    movss [this].T1.m_r4,c
    mov [this].T1.m_dq,d
    exitm<mov [this].T1.m_dd,e>
    endm

.template T2 fastcall
    m_db    db ?
    m_dw    dw ?
    m_r4    real4 ?
    Clear   proc
    Init    proc :word, :byte, :real4
   .ends

T2_Clear macro this
    mov [this].T2.m_db,0
    mov [this].T2.m_dw,0
    exitm<mov [this].T2.m_r4,0.0>
    endm

T2_Init macro this, a, b, c          ; rcx, dx, r8b, xmm3
    mov [this].T2.m_dw,a
    mov [this].T2.m_db,b
    exitm<movss [this].T2.m_r4,c>
    endm

.code

foo1 proc
  local f:T2, s:T1
    f.Clear()
    f.Init(s.m_dw,s.m_db,3.0)
    s.Clear()
    s.Init(f.m_dw,f.m_db,f.m_r4,4,5)
    ret
    endp

; v2.31.30: : public template

.template T3
    atom        db ?
    T3          proc :ptr
    Release     proc
   .ends

.class C1 : public T3
    C1          proc :ptr
   .ends

foo2 proc
  local t:T3, c:C1
    mov c.lpVtbl,rax ; lpVtbl added to class
    mov c.atom,al
    ret
    endp

; v2.31.31: inline argument count

.template constructor
    atom byte ?
    .inline constructor :abs, :abs, :abs {
        nop
        ifnb <_3>
            nop
        endif
        }
    Release proc
   .ends

foo3 proc
   .new c:constructor(1, 2.0)
    ret
    endp

; v2.31.32: vararg

.template Pen
    atom byte ?
    Pen proc :vararg
    Pen_Pen macro this, _1, _2:=<1.0>, _3:=<0>
        ifb <_1>
            this.Pen0()
        elseif TYPEOF(_1) eq 2
            this.Pen1(_1, _2, _3, rcx)
        else
            this.Pen2(_1, _2)
        endif
        lea rax,this
        exitm<>
        endm
    .inline Pen0 {
        mov dl,0
        }
    .inline Pen1 :word, :real4, :word, :ptr {
        mov dl,1
        }
    .inline Pen2 :ptr, :real8 {
        mov dl,2
        }
    .ends

foo4 proc

    ; only non-vararg args loded by INVOKE: lea rcx,a
    ; The macro is served with the actual arg-list

   .new a:Pen()            ; Pen_Pen(a)
   .new b:Pen([rbx], 2.0)  ; Pen_Pen(b, [rbx], 2.0)
   .new c:Pen(ax)          ; Pen_Pen(c, ax)
    ret
    endp

; v2.31.43 - inline id > 32 byte

.template D2D1_HWND_RENDER_TARGET_PROPERTIES
    a dd ?
    b dd ?
    c dd ?
    d dd ?
    .inline D2D1_HWND_RENDER_TARGET_PROPERTIES :abs=<0>, :abs=<1>, :abs=<2>, :abs=<3>, :vararg {
        mov this.a,_1
        mov this.b,_2
        mov this.c,_3
        mov this.d,_4
        }
    .ends

foo5 proc
   .new b:D2D1_HWND_RENDER_TARGET_PROPERTIES(4)
    ret
    endp

; v2.31.44 - .new Class(...) : a(0), b(2)[, ...]

.template RECT

    left    sdword ?
    top     sdword ?
    right   sdword ?
    bottom  sdword ?

    .inline RECT :vararg {
        ifidn typeid(this),<RECT>
            this.mem_RECT(_1)
        else
            [rcx].RECT.typeid(this)(_1)
        endif
        }

    .inline mem_RECT :abs, :abs, :abs, :abs, :vararg {
        ifnb <_1>
            mov this.left,    _1
        endif
        ifnb <_2>
            mov this.top,     _2
        endif
        ifnb <_3>
            mov this.right,   _3
        endif
        ifnb <_4>
            mov this.bottom,  _4
        endif
        }

    .inline ptrRECT :abs, :abs, :abs, :abs {
        ifnb <_1>
            mov [this].RECT.left,    _1
        endif
        ifnb <_2>
            mov [this].RECT.top,     _2
        endif
        ifnb <_3>
            mov [this].RECT.right,   _3
        endif
        ifnb <_4>
            mov [this].RECT.bottom,  _4
        endif
        }

    .inline imm :vararg {
       .new rect:RECT
        rect.mem_RECT(_1)
        lea rax,rect
        }

    .inline Init :abs, :abs, :abs, :abs {
        ifnb <_1>
            mov [this].RECT.left,    _1
        endif
        ifnb <_2>
            mov [this].RECT.top,     _2
        endif
        ifnb <_3>
            mov [this].RECT.right,   _3
        endif
        ifnb <_4>
            mov [this].RECT.bottom,  _4
        endif
        }
    .inline Clear {
        xor eax,eax
        mov [this],rax
        mov [this+8],rax
        }
    .ends

foo6 proc p:ptr RECT
    ret
    endp

foo7 proc
    RECT()
    RECT(1, 2, 3)
    foo6(RECT(100, 200))

    RECT() : left(0), top(0), right(0), bottom(0)

    .new RECT()       : right(1)
    .new S:RECT()     : right(2)
    .new D:ptr RECT() : right(3)

    D.Clear()
    D.Init(1, 2)
    ret
    endp

; v2.31.45 - fixed bug in macro local counter
;
; x maxro
;  local y
;  .new y:x --> creates a new instance for each call
;

.template RECT2

    left    sdword ?
    top     sdword ?
    right   sdword ?
    bottom  sdword ?

    .inline RECT2 :vararg {
        ifidn typeid(this),<RECT2>
            this.mem_RECT2(_1)
        else
            [rcx].RECT2.typeid(this)(_1)
        endif
        }

    .inline mem_RECT2 :abs, :abs, :abs, :abs, :vararg {
        ifnb <_1>
            mov this.left,    _1
        endif
        ifnb <_2>
            mov this.top,     _2
        endif
        ifnb <_3>
            mov this.right,   _3
        endif
        ifnb <_4>
            mov this.bottom,  _4
        endif
        }

    .inline ptrRECT2 :abs, :abs, :abs, :abs {
        ifnb <_1>
            mov [this].RECT2.left,    _1
        endif
        ifnb <_2>
            mov [this].RECT2.top,     _2
        endif
        ifnb <_3>
            mov [this].RECT2.right,   _3
        endif
        ifnb <_4>
            mov [this].RECT2.bottom,  _4
        endif
        }

    .inline imm :vararg {
      local rc
       .new rc:RECT2
        rc.mem_RECT2(_1)
        lea rax,rc
        }

    .inline Init :abs, :abs, :abs, :abs {
        ifnb <_1>
            mov [this].RECT2.left,    _1
        endif
        ifnb <_2>
            mov [this].RECT2.top,     _2
        endif
        ifnb <_3>
            mov [this].RECT2.right,   _3
        endif
        ifnb <_4>
            mov [this].RECT2.bottom,  _4
        endif
        }
    .inline Clear {
        xor eax,eax
        mov [this],rax
        mov [this+8],rax
        }
    .ends

foo8 proc p:ptr RECT2
    ret
    endp

foo9 proc

    RECT2()
    RECT2(1, 2, 3)

    foo8( RECT2(100, 200) )

    RECT2() : left(0), top(0), right(0), bottom(0)

   .new RECT2()       : right(1)
   .new S:RECT2()     : right(2)
   .new D:ptr RECT2() : right(3)

    D.Clear()
    D.Init(1, 2)
    ret
    endp

; v2.31.46

foo10 proc

    ; @easycode: TYPE(<float>) failed within a macro()
    ;
    ; returned 16 (size of real16)
    ;
    mov eax,@CatStr(<!">, %(TYPEOF(5.0)), <!">)
    ;
    ; recursive typeid(?, ...)typeid(?, ...)
    ;
    ; skippes <?> as part of <name>
    ;
%   ifidn <typeid(rax)typeid(rax)>,<qwordqword>
        mov eax,0
    else
        mov eax,-1
    endif
    ret
    endp

; v2.31.47 - public inline

.template X11
    atom byte ?
    .inline A :vararg { nop }
    .ends

.template Y11 : public X11
    .inline B :vararg { nop }
    .ends

.template T11 : public Y11
    .inline T11 :vararg {}
    .inline C :vararg { nop }
    .ends

foo11 proc
   .new a:T11()
    a.A() ; nop
    a.B() ; nop
    a.C() ; nop
    ret
    endp

; v2.32.28 - .static 64-bit

.template T12
    atom byte ?
    .static T12 { mov this.atom,0 }
    .static b  { mov this.atom,1 }
    .ends

foo12 proc
  .new f:T12()
    f.b()
    ret
    endp

; v2.32.44 - duplicated names

.template T13
    double real8 ?
   .inline double { retm<[rcx].T13.double> }
   .ends

foo13 proc
   .new a:ptr T13
    mov rax,a.double()
    ret
    endp

; v2.32.58 - inline pointer indirection

.template T14
    atom byte ?
    .inline A { nop }
    .ends

.class C14
    p ptr T14 ?
    .inline C14 {}
    Relase proc
   .ends

foo14 proc
  .new a:ptr C14()
    a.p.A() ; nop
    ret
    endp

    end
