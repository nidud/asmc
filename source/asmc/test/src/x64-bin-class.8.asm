
; v2.41.10: Local/Global scope and memory handling

option casemap:none, win64:3

size_t typedef qword

.data
 count dd 0

.code

 malloc proc size:size_t
    ret
    endp
 free proc p:ptr
    ret
    endp
 my_malloc proc size:size_t
    ret
    endp
 my_free proc p:ptr
    ret
    endp
 Release proc
    ret
    endp

 ; 1. Default: malloc/free

 .class Foo
    Foo     proc
    Release proc
   .ends

 Foo::Foo proc
    .return( ::new(Foo) )
    endp

 Foo::Release proc
    ::delete(ldr(this))
    ret
    endp

 ; 2. my_malloc/ my_free

  option new:<my_malloc>, delete:<my_free>

 .class Bar
    Bar     proc
    Release proc
    new     proc
    delete  proc
   .ends

 Bar::Bar proc
    .return( ::new(Bar) )
    endp

 Bar::Release proc
    ::delete( ldr(this) )
    ret
    endp

 Bar::new proc
    ret
    endp

 Bar::delete proc
    ret
    endp

 ; 3. static new/delete

 .class Baz
    count   dd ?
    Baz     proc
    Release proc
    Scope   proc
    .static new :size_t
    .static delete :ptr
   .ends

 Baz::Baz proc
    .return( ::new(Baz) )
    endp

 Baz::Release proc
    ::delete( ldr(this) )
    ret
    endp

 Baz::new proc size:size_t
    malloc( ldr(size) )
    ret
    endp

 Baz::delete proc pBar:ptr
    free( ldr(pBar) )
    ret
    endp

 ; 4. Global/Local scope

 assume class:rcx

 Baz::Scope proc
    Release()
    dec count
    ::Release()
    dec ::count
    ret
    endp

    end
