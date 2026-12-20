Asmc Macro Assembler Reference

## @ComAlloc

**@ComAlloc(** _ClassName_ [[**,** _expression1_ [[**,** _expression2_ ]]]] **)**

Macro function that allocates a [`.CLASS`](../directive/dot-class.md) or [`.COMDEF`](../directive/dot-comdef.md) object. Returns a pointer to the new object.

#### Parameters

- @ComAlloc( _ClassName_ )
- @ComAlloc( _ClassName_, _extra_ )
- @ComAlloc( _ClassName_, _vtable_ )
- @ComAlloc( _ClassName_, _vtable_, _extra_ )

If _expression1_ evaluates to a label or register _vtable_ is assumed; _expression2_ may be a CONST value or register. Note that the _vtable_ argument has to be a nonvolatile-register but the _extra_ argument do not.

Data members of the new object are initialized to zero. If a _vtable_ is assumed, the first member of the new object is set to the _vtable_ value.

Undefined members of the _vtable_ are resolved by selecting the first (topmost) occurrence of the member function.

#### Example

```
.class A            ; top level class
    foo proc        ; external A_foo
   .ends
.class B : public A ; derived class
    bar proc        ; external B_bar
   .ends
.class N : public B ; derived class
    N proc          ; constructor for N
    member1 proc    ; local N_member1
    member2 proc    ; external N_member2
   .ends
N::member1 proc     ; local N_member1
    ret
    endp
N::N proc           ; constructor for N
    @ComAlloc(N)    ; allocate N + NVtbl = { A_foo, B_bar, N_member1, N_member2 }
    ret             ; return pointer to new N
    endp
```

#### See Also

[Macro Functions](macro-functions.md) | [Symbols Reference](readme.md)
