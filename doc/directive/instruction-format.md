Asmc Macro Assembler Reference

# Instruction Format

## Syntax

Instructions are written in source code according to this syntax:

_prefix mnemonic operand-list_

## Prefix

You can prefix some instructions with keywords that set options for how the instruction is encoded. The REP, REPE, REPZ, REPNE, and REPNZ keywords are used with string instructions to do memcpy or strlen kinds of operations in a single instruction. The LOCK keyword makes certain operations on memory operands atomic. You can combine it with the XACQUIRE and XRELEASE keywords to do Hardware Lock Elision (HLE) on supported processors, which allows greater transactional parallelism in certain cases.

The remaining prefixes control how AVX instructions are encoded.

<table>
<tr><td><b>Keyword</b></td><td><b>Usage</b></td></tr>
<tr><td><b>REP</b></td><td>Repeat the string operation by the count in (E)CX.</td></tr>
<tr><td><b>REPE, REPZ</b></td><td>Repeat the string operation while the comparison is equal, limited by the count in (E)CX.</td></tr>
<tr><td><b>REPNE, REPNZ</b></td><td>Repeat the string operation while the comparison is not-equal, limited by the count in (E)CX.</td></tr>
<tr><td><b>LOCK</b></td><td>Perform the operation atomically on a memory operand.</td></tr>
<tr><td><b>XACQUIRE</b></td><td>Begin an HLE transaction, most often used with LOCK prefix.</td></tr>
<tr><td><b>XRELEASE</b></td><td>Complete an HLE transaction, most often used with LOCK prefix.</td></tr>
<tr><td><b>{vex}, VEX</b></td><td>Encode an AVX instruction using a VEX prefix.</td></tr>
<tr><td><b>{vex2}, VEX2</b></td><td>Encode an AVX instruction using a 2-byte VEX prefix.</td></tr>
<tr><td><b>{vex3}, VEX3</b></td><td>Encode an AVX instruction using a 3-byte VEX prefix.</td></tr>
<tr><td><b>{evex}, EVEX</b></td><td>Encode an AVX instruction using an EVEX prefix.</td></tr>
<tr><td><b>{load}</b></td><td>Prefer load-form instruction.</td></tr>
<tr><td><b>{store}</b></td><td>Prefer store-form instruction.</td></tr>
<tr><td><b>{nf}</b></td><td>Suppress RFLAGS Updates.</td></tr>
<tr><td><b>{zu}</b></td><td>Zero Upper prefix.</td></tr>
</table>

A prefix must be the first token on the instruction line. Multiple prefixes may be used, but only one of each type is allowed.
```
{evex} cmp rax, rdx
{nf} {store} add rax, rdx
```

### Operand decorators

Decoraters must be located before the operand list. For `ccmp<cc>` / `ctest<cc>` mnemonics the `{dfv=of,sf,zf,cf}` decorator may be used.

```
ccmpne {dfv=of,zf} rax, rdx
ctestz {dfv=} eax, 1
```

### Modifiers

Modifiers must be located after the first operand.
```
  vsubps ymm0 {k4}{z}, ymm1, ymm2
  vmulps zmm0, zmm1, [rcx]{1to16}
  vdivps zmm0, zmm1, zmm2 {rz-sae}
  vmaxss xmm1, xmm2, xmm3 {sae}
```

<table>
<tr><td><b>{sae}</b></td><td>Suppress All Exceptions</td></tr>
<tr><td><b>{k1}</b></td><td>Merge Mask</td></tr>
<tr><td><b>{k1}{z}</b></td><td>Zero Mask</td></tr>
<tr><td><b>{rn-sae}</b></td><td>Round to nearest or even</td></tr>
<tr><td><b>{rd-sae}</b></td><td>Round toward negative infinity</td></tr>
<tr><td><b>{ru-sae}</b></td><td>Round toward positive infinity</td></tr>
<tr><td><b>{rz-sae}</b></td><td>Round toward zero</td></tr>
<tr><td><b>{1to..}</b></td><td>Embedded Broadcast</td></tr>
</table>

### EVEX

The Enhanced Vector Extension (EVEX) encoding prefix will be omitted by using an EVEX exclusive instruction or any of the extended SIMD registers. A preceding prefix may be used for EVEX encoding of other instructions.

### Vector assignment

Vector assignment is a special form of instruction that allows you to assign multiple values to a vector register in a single instruction. Valid types for vector assignment include integers and floating-point values. The number of values assigned must match the size of the vector register being used. The syntax for vector assignment is as follows:
```
  addpd xmm0, { 1.0, 2.0 }            ; vector assignment of 2 double-precision floating-point values
  movaps xmm0, { 1.0, 2.0, 3.0, 4.0 } ; vector assignment of 4 single-precision floating-point values
```

#### See Also

[Directives Reference](readme.md) | [Option AVXENCODING](option-avxencoding.md)
