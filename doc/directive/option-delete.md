Asmc Macro Assembler Reference

## OPTION DELETE

**OPTION DELETE**:[ &lt;_proc_&gt; | none ]

Specifies the default deallocation procedure invoked by the `::delete` operator when no class-specific `ClassName::delete` static method is defined.

By default, _proc_ is set to `free`.

#### Parameters

&lt;_proc_&gt;

The name of the deallocation procedure to call enclosed in angle brackets. The procedure must accept a single pointer argument (`ptr`) and follow the active calling convention.

_none_

Restores the default behavior.

#### Remarks

`OPTION DELETE` sets the module-wide fallback deallocator used by `::delete(ptr)`. If a class defines a static `ClassName::delete` procedure, `::delete` calls that class-specific procedure instead of _proc_.

#### Example

```asm
option new:<PoolAlloc>, delete:<PoolFree>

.code
 Node::Release proc
    ; Calls PoolFree(this) unless Node::delete is defined
    ::delete(this)
    ret
    endp
```

#### See Also

[Option](option.md) | [Directives Reference](readme.md) | [Option new](option-new.md) | [::new / ::delete](../operator/operator-double-colon.md)

