Asmc Macro Assembler Reference

## .CLASS

**.CLASS** _name_ [[ _type_ ]] [[ : public _class_ ]]

A class in Asmc is a user-defined data type that acts as a COM interface for creating objects. It bundles data (variables) and behavior (functions) together into a single unit, forming the foundation of object-oriented programming in Asmc.

### Core Components

- **Data members**. Variables declared inside the class that store an object's state or attributes.
- **Member functions**. Functions (methods) defined inside the class that perform operations on its data.
- **Constructors**. Special member functions with the same name as the class that automatically run when a new object is created to initialize its data.

### Data members

The first data entry (lpVtbl ptr _ClassNameVtbl_ ?) is added by the assembler. Additional data members may be defined as regular struct members.

### Member functions

Member functions are defined as regular `proc` declarations where a `this` pointer will be added as the first parameter:

- _name_ `proc` [[ _parameters_ ]] 

Static member functions (without a `this` pointer) are defined with the `.static` prefix:

- `.static` _name_ [[ _parameters_ ]]

### Constructors

A constructor is a special member function that has the same name as the class. It is automatically called when a new object of the class is created, allowing for initialization of the object's data members.

The default allocator for a class object is `malloc`. If a `new` function is defined and the `::new` operator is used to allocate a class object, Asmc invokes `ClassName_new(size_t)` as a static function to allocate raw memory. Otherwise, the procedure configured by `OPTION NEW` (default: `malloc`). If a `delete` function is defined and the `::delete` operator is used to deallocate a class object, Asmc invokes `ClassName_delete(ptr)` as a static function to release the memory. Otherwise, the procedure configured by `OPTION DELETE` (default: `free(ptr)`). The allocated memory is zero-initialized and the `lpVtbl` pointer is assigned automatically.

### Remarks

Because `new` and `delete` may be used as method names inside `.CLASS` interfaces, the scope-resolution prefix `::` is required so `new` and `delete` do not become reserved keywords.

```
.class Node
    count   size_t ?
    next    ptr Node ?

    Node    proc
    Release proc

    ; Overloaded allocator and deallocator

    .static new :size_t
    .static delete :ptr
    .ends
```

Note that when using the overloaded (or default) allocator there is no direct link between the `new` method and the `::new` constructor (an alias of [`@ComAlloc`](../symbol/at-comalloc.md)). The `new` method is responsible for allocating memory, while the `::new` constructor creates and initializes the object. Similarly, the `delete` method is responsible for deallocating memory, while the `Release` method cleans up any resources used by the object.
```
Node::Node proc
    .return( ::new( Node ) )
    endp
```

### Scope and Member Access

The scope for memory pointers is global for member functions provided the type of the pointer is known.
```
 pClass.m_pRT.FillEllipse(&ellipse, brush)
```

Scope inferred from an active `ASSUME class:reg` directive will have direct access to the class members.
```
assume class:rbx
```

```
Node::Release proc
    .while ( rbx )
        mov rcx,rbx
        mov rbx,next
        ::delete( rcx )
    .endw
    ret
    endp
```

`Release()` uses standard unqualified name lookup (finding a member function inside the current class first), whereas `::Release()` uses the global scope resolution operator `::` to bypass class/local scopes and call a global function.

```
Release proto
externdef count:size_t

Node::Scope proc
    mov rax,count   ; Node::count
    mov rax,::count ; global count
    Release()       ; Node::Release()
    ::Release()     ; global Release()
    ret
    endp
```

#### See Also

[Conditional Control Flow](conditional-control-flow.md) | [.COMDEF](dot-comdef.md) | [Option new](option-new.md)

