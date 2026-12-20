Asmc Macro Assembler Reference

## OPTION NEW

**OPTION NEW**:[ &lt;_proc_&gt; | none ]

Specifies the default allocation procedure invoked by the `::new` operator (alias [`@ComAlloc`](../symbol/at-comalloc.md)) when no class-specific `ClassName::new` static method is defined.

By default, _proc_ is set to `malloc`.

#### Parameters

&lt;_proc_&gt;

The name of the allocation procedure to call enclosed in angle brackets. The procedure must accept a single `size_t` byte-count argument and return a pointer in `rax` (or `eax` in 32-bit mode), or `NULL` on failure.

_none_

Restores the default behavior.

#### Remarks

`OPTION NEW` sets the module-wide fallback allocator used by `::new(...)`. If a class defines a static `ClassName::new` procedure, `::new` calls that class-specific procedure instead of _proc_.

#### Example

```asm
option new:<PoolAlloc>, delete:<PoolFree>

.code
 Node::Node proc
    ; PoolAlloc(sizeof(Node)) is called to create the new object unless Node::new is defined
    .return( ::new(Node) )
    endp
```

#### See Also

[Option](option.md) | [Directives Reference](readme.md) | [Option delete](option-delete.md) | [::new / ::delete](../operator/operator-double-colon.md)
