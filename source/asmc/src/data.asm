; DATA.ASM--
;
; Copyright (c) The Asmc Contributors. All rights reserved.
; Consult your license regarding permissions and restrictions.
;
; Description: data definition. handles
;       - directives DB,DW,DD,...
;       - predefined types (BYTE, WORD, DWORD, ...)
;       - arbitrary types
;

include float.inc
ifndef __UNIX__
include stringapiset.inc ; MultiByteToWideChar()
endif

include asmc.inc
include memalloc.inc
include parser.inc
include expreval.inc
include input.inc
include fixup.inc
include listing.inc
include segment.inc
include types.inc
include fastpass.inc
include tokenize.inc
include macro.inc
include omf.inc
include qfloat.inc

data_item proto __ccall :ptr int_t, :token_t, :asym_t, :uint_32, :asym_t, :uint_32, :int_t, :int_t, :int_t, :int_t

externdef szNull:char_t

OutputDataBytes macro x, y
    exitm<OutputBytes( x, y, NULL )>
    endm

; initialize an array inside a structure
; if there are no brackets, the next comma, '>' or '}' will terminate
;
; valid initialization are:
; - an expression, might contain DUP or a string enclosed in quotes.
; - a literal enclosed in <> or {} which then is supposed to contain
;   single items.

    .code

    option proc:private


AsmerrSymName proc fastcall error:int_t, sym:asym_t
    lea rax,@CStr("")
    .if rdx
        mov rax,[rdx].asym.name
    .endif
    asmerr( ecx, rax )
    ret
    endp


    assume rbx:token_t, rdi:asym_t

InitializeArray proc __ccall uses rsi rdi rbx f:asym_t, pi:ptr int_t, tokenarray:token_t

  local oldofs:uint_32
  local no_of_bytes:uint_32
  local i:int_t
  local j:int_t
  local lvl:int_t
  local old_tokencount:int_t
  local bArray:char_t
  local rc:int_t

    ldr rdx,pi
    mov i,[rdx]
    imul ebx,eax,asm_tok
    add rbx,tokenarray
    mov rdi,f

    mov oldofs,GetCurrOffset()
    mov no_of_bytes,SizeFromMemtype( [rdi].mem_type, USE_EMPTY, [rdi].type )

    ; If current item is a literal enclosed in <> or {}, just use this
    ; item. Else, use all items until a comma or EOL is found.

    .if ( [rbx].token != T_STRING ||
        ( [rbx].string_delim != '<' &&  [rbx].string_delim != '{' ) )

        ; scan for comma or final. Ignore commas inside DUP argument

        .for( edx = i, rsi = rbx, ecx = 0,
              bArray = FALSE : [rbx].token != T_FINAL: edx++, rbx += asm_tok )
            .if ( [rbx].token == T_OP_BRACKET )
                inc ecx
            .elseif ( [rbx].token == T_CL_BRACKET )
                dec ecx
            .elseif ( ecx == 0 && [rbx].token == T_COMMA )
                .break
            .elseif ( [rbx].token == T_RES_ID && [rbx].tokval == T_DUP )
                mov bArray,TRUE
            .elseif ( ( no_of_bytes == 1 || ; added @v2.34.51
                      ( no_of_bytes == 2 && ( MODULE.wstring || MODULE.LStringUsed ) ) ) &&
                      [rbx].token == T_STRING && ( [rbx].string_delim == '"' || [rbx].string_delim == "'" ) )
                mov bArray,TRUE
            .endif
        .endf
        mov rcx,pi
        mov [rcx],edx
        .if ( bArray == FALSE )
            mov rbx,rsi
            .return( asmerr( 2181, [rbx].tokpos ) )
        .endif

        mov rcx,[rbx].tokpos
        mov rbx,rsi
        sub rcx,[rbx].tokpos
        mov rsi,f

        ; v2.07: accept an "empty" quoted string as array initializer for byte arrays

        .if ( ecx == 2 && [rdi].total_size == [rdi].total_length &&
              ( [rbx].string_delim == '"' || [rbx].string_delim == "'" ) )
            mov rc,NOT_ERROR
        .else
            mov lvl,i ;; i must remain the start index
            movzx ecx,[rdi].mem_type
            and ecx,MT_FLOAT
            mov rc,data_item( &lvl, tokenarray, NULL, no_of_bytes,
                    [rdi].type, 1, FALSE, ecx, FALSE, edx )
        .endif

    .else

        ; initializer is a literal

        mov rcx,pi
        inc dword ptr [rcx]
        mov old_tokencount,TokenCount
        inc eax
        mov j,eax

        ; if the string is empty, use the default initializer

        .if ( [rbx].stringlen == 0 )
            mov TokenCount,Tokenize( &[rdi].ivalue, j, tokenarray, TOK_RESCAN )
        .else
            mov TokenCount,Tokenize( [rbx].string_ptr, j, tokenarray, TOK_RESCAN )
        .endif
        movzx ecx,[rdi].mem_type
        and ecx,MT_FLOAT
        mov rc,data_item( &j, tokenarray, NULL, no_of_bytes, [rdi].type, 1,
                FALSE, ecx, FALSE, TokenCount )
        mov TokenCount,old_tokencount
    .endif

    ; get size of array items

    GetCurrOffset()
    sub eax,oldofs
    mov no_of_bytes,eax

    .if ( eax > [rdi].total_size )

        mov rc,asmerr( 2036, [rbx].tokpos )

    .elseif ( eax < [rdi].total_size )

       .new filler:char_t = 0
        mov rcx,CurrSeg
        .if rcx
            mov rcx,[rcx].asym.seginfo
        .endif
        .if ( rcx && [rcx].seg_info.segtype == SEGTYPE_BSS )

            mov eax,[rdi].total_size
            sub eax,no_of_bytes
            SetCurrOffset( CurrSeg, eax, TRUE, TRUE )
        .else

            ; v2.07: if element size is 1 and a string is used as initial value,
            ; pad array with spaces!

            .if ( [rdi].total_size == [rdi].total_length &&
                ( [rdi].ivalue[0] == '"' || [rdi].ivalue[0] == "'" ) )
                mov filler,' '
            .endif
            mov eax,[rdi].total_size
            sub eax,no_of_bytes
            FillDataBytes( filler, eax )
        .endif
    .endif
    .return( rc )
    endp


; initialize a STRUCT/UNION/RECORD data item
; index:    index of initializer literal
; symtype:  type of data item
; embedded: is != NULL if proc is called recursively
;
; up to v2.08, this proc did emit ASM lines with simple types
; to actually "fill" the structure.
; since v2.09, it calls data_item() directly.
;
; Since this function may be reentered, it's necessary to save/restore
; global variable TokenCount.

InitStructuredVar proc __ccall public uses rsi rdi rbx index:int_t, tokenarray:token_t,
        symtype:asym_t, pOpndx:expr_t, embedded:asym_t

   .new nextofs:int_32
   .new i:int_t
   .new j:int_t
   .new no_of_bytes:int_t
   .new oldcnt:int_t = TokenCount
   .new oldend:string_t
   .new dwRecInit:uint_64
   .new is_record_set:int_t
   .new opndx:expr

    mov rax,StringBufferEnd
    sub rax,StringBuffer
    mov oldend,rax

    imul ebx,index,asm_tok
    add rbx,tokenarray
    mov rsi,embedded

    .if ( [rbx].token == T_STRING )
        ;
        ; v2.08: no special handling of {}-literals anymore
        ;
        .if ( [rbx].string_delim != '<' && [rbx].string_delim != '{' )
            .return( asmerr( 2045 ) )
        .endif
        mov eax,TokenCount
        inc eax
        mov i,eax

        mov TokenCount,Tokenize( [rbx].string_ptr, i, tokenarray, TOK_RESCAN )

        ; once TokenCount has been modified, don't exit without
        ; restoring this value!

    .elseif ( rsi && ( [rbx].token == T_COMMA || [rbx].token == T_FINAL ) )
        mov i,TokenCount
    .else
        .return( asmerr( 2181 ) )
    .endif
    imul ebx,i,asm_tok
    add rbx,tokenarray

    mov rsi,symtype
    .if ( [rsi].asym.typekind == TYPE_RECORD )

        xor eax,eax
        mov size_t ptr dwRecInit,rax
ifndef _WIN64
        mov dword ptr dwRecInit[4],eax
endif
        mov is_record_set,eax
    .endif

    ;; scan the STRUCT/UNION/RECORD's members

    mov rdx,[rsi].asym.structinfo
    .for ( rdi = [rdx].struct_info.head : rdi : rdi = [rdi].next )

        ; is it a RECORD field?

        .if ( [rdi].mem_type == MT_BITS )

            .if ( [rbx].token == T_COMMA || [rbx].token == T_FINAL )
                .if ( [rdi].ivalue && [rdi].ivalue != ':' )
                    mov j,TokenCount
                    inc j
                    mov ecx,Tokenize( &[rdi].ivalue, j, tokenarray, TOK_RESCAN )
                    EvalOperand( &j, tokenarray, ecx, &opndx, 0 )
                    mov is_record_set,TRUE
                .else
                    mov opndx.value,0
                    mov opndx.hvalue,0
                    mov opndx.kind,EXPR_CONST
                    ;mov opndx.quoted_string,NULL
                .endif
            .else
                .ifd ( EvalOperand( &i, tokenarray, TokenCount, &opndx, 0 ) == ERROR )
                    .break
                .endif
                mov is_record_set,TRUE
            .endif
            ;
            ; v2.20: accept string literals as record field value
            ;
            .if ( opndx.kind != EXPR_CONST )
                asmerr( 2026 )
            .endif

            ; fixme: max bits in 64-bit is 64 - see MAXRECBITS!

            movzx ecx,[rdi].bitf_bits
            .if ( ecx < 32 )
                mov eax,1
                shl eax,cl
                .if ( opndx.uvalue >= eax )
                    asmerr( 2071 )
                .endif
            .endif
            movzx ecx,[rdi].bitf_offs
            .if ( ecx < 64 )
                mov eax,opndx.value
                mov edx,opndx.hvalue
                .if ( cl < 32 )
                    shld edx,eax,cl
                    shl eax,cl
                .else
                    and ecx,31
                    mov edx,eax
                    xor eax,eax
                    shl edx,cl
                .endif
                or dword ptr dwRecInit,eax
                or dword ptr dwRecInit[4],edx
            .endif

        .elseif ( [rdi].ivalue == 0 )  ;; embedded struct?

            InitStructuredVar( i, tokenarray, [rdi].type, pOpndx, rdi )
            .if ( [rbx].token == T_STRING )
                inc i
            .endif

        .elseif ( [rdi].isarray && [rbx].token != T_FINAL && [rbx].token != T_COMMA )

            .ifd ( InitializeArray( rdi, &i, tokenarray ) == ERROR )

                imul ebx,i,asm_tok
                add rbx,tokenarray
               .break
            .endif

        .elseif ( [rdi].total_size == [rdi].total_length &&
                  [rbx].token == T_STRING && [rbx].stringlen > 1 &&
                  ( [rbx].string_delim == '"' || [rbx].string_delim == "'" ) )

            ; v2.07: it's a byte type, but no array, string initializer must have true length 1

            asmerr( 2041 )
            inc i

        .else

            mov no_of_bytes,SizeFromMemtype( [rdi].mem_type, USE_EMPTY, [rdi].type )

            .if ( [rbx].token == T_FINAL || [rbx].token == T_COMMA )

               .new token:int_t = TokenCount
                inc eax
                mov j,eax
                mov TokenCount,Tokenize( &[rdi].ivalue, eax, tokenarray, TOK_RESCAN )
                mov cl,[rdi].mem_type
                and ecx,MT_FLOAT
                data_item( &j, tokenarray, NULL, no_of_bytes, [rdi].type, 1, FALSE, ecx, FALSE, TokenCount )
                mov TokenCount,token

            .else

                ; ignore commas enclosed in () ( might occur inside DUP argument! ).

                .for ( j = i, rax = rbx, edx = 0, ecx = 0: [rbx].token != T_FINAL: rbx += asm_tok, i++ )

                    .if ( [rbx].token == T_OP_BRACKET )
                        inc edx
                    .elseif ( [rbx].token == T_CL_BRACKET )
                        dec edx
                    .elseif ( edx == 0 && [rbx].token == T_COMMA )
                        .break
                    .elseif ( [rbx].token == T_RES_ID && [rbx].tokval == T_DUP )
                        inc ecx ;; v2.08: check added
                    .endif
                .endf

                .if ( ecx )

                    asmerr( 2181, [rax].asm_tok.tokpos )

                .else

                    mov cl,[rdi].mem_type
                    and ecx,MT_FLOAT

                    .ifd ( data_item( &j, tokenarray, NULL, no_of_bytes,
                            [rdi].type, 1, FALSE, ecx, FALSE, i ) == ERROR )

                        asmerr( 2104, [rdi].name )
                    .endif
                .endif
            .endif
        .endif
        imul ebx,i,asm_tok
        add rbx,tokenarray

        ; Add padding bytes if necessary (never inside RECORDS!).
        ; f->next == NULL : it's the last field of the struct/union/record

        .if ( [rsi].asym.typekind != TYPE_RECORD )
            .if ( [rdi].next == NULL || [rsi].asym.typekind == TYPE_UNION )
                mov nextofs,[rsi].asym.total_size
            .else
                mov rcx,[rdi].next
                mov nextofs,[rcx].asym.offs
            .endif
            mov ecx,[rdi].offs
            add ecx,[rdi].total_size
            .if ( ecx < eax )
                sub eax,ecx
                SetCurrOffset( CurrSeg, eax, TRUE, TRUE )
            .endif
        .endif

        ; for a union, just the first field is initialized

        .break .if ( [rsi].asym.typekind == TYPE_UNION )

        .if ( [rdi].next != NULL )

            .if ( [rbx].token != T_FINAL )
                .if ( [rbx].token == T_COMMA )
                    inc i
                    add rbx,asm_tok
                .else
                    asmerr(2008, [rbx].tokpos )
                    .while ( [rbx].token != T_FINAL && [rbx].token != T_COMMA )
                        inc i
                        add rbx,asm_tok
                    .endw
                .endif
            .endif
        .endif
    .endf
    .if ( [rsi].asym.typekind == TYPE_RECORD )

        ; v2.20: for records, always use pOpndx to return the value;
        ; previously, OutputDataBytes/SetCurrOffset was called here!

        ; v2.41.07: this needs to be handle here (Embedded C-Record)

        mov rcx,pOpndx
        .if ( rcx )
            mov [rcx].expr.scale,is_record_set ; tell the caller if initialized data exists
            mov [rcx].expr.llvalue,dwRecInit
        .else
            mov al,[rsi].asym.mem_type
            mov ecx,4
            .switch pascal al
            .case MT_BYTE : mov ecx,1
            .case MT_WORD : mov ecx,2
            .case MT_QWORD: mov ecx,8
            .endsw
            .if ( is_record_set )
                OutputDataBytes( &dwRecInit, ecx )
            .else
                SetCurrOffset( CurrSeg, ecx, TRUE, TRUE )
            .endif
        .endif
    .endif
    .if ( [rbx].token != T_FINAL )
        asmerr( 2167, [rbx].tokpos )
    .endif

    ; restore token status

    mov TokenCount,oldcnt
    mov rax,oldend
    add rax,StringBuffer
    mov StringBufferEnd,rax
    .return( NOT_ERROR )
    endp


;
; convert a string into little endian format - ( LSB 1st, LSW 1st ... etc ).
; <len> is the TYPE, may be 2,4,6,8,10?,16
;

little_endian proc fastcall uses rbx src:string_t, len:dword

    ; v2.06: input and output buffer must be different!

    mov rbx,StringBufferEnd
    .for ( : edx > 1 : rbx++, rcx++, edx-- )
        dec edx
        mov al,[rcx+rdx]
        mov [rbx],al
        mov al,[rcx]
        mov [rbx+rdx],al
    .endf
    .if ( edx )
        mov al,[rcx]
        mov [rbx],al
    .endif
    .return( StringBufferEnd )
    endp


output_float proc __ccall uses rsi opnd:ptr expr, size:dword

  ; v2.07: buffer extended to max size of a data item (=32).
  ; test case: XMMWORD REAL10 ptr 1.0

  local i:int_t
  local buffer[32]:char_t
    assume rsi:ptr expr
    ldr rsi,opnd
    .if ( [rsi].mem_type != MT_REAL16 )
        tmemset( &buffer, 0, sizeof( buffer ) )
        SizeFromMemtype( [rsi].mem_type, USE_EMPTY, NULL )
        .if ( eax > size )
            asmerr( 2156 )
        .elseif ( eax != size )
            quad_resize( rsi, eax )
        .endif
        OutputDataBytes( rsi, size )
    .else
         .if ( size != 16 )
            quad_resize( rsi, size )
         .endif
        OutputDataBytes( &[rsi].chararray, size )
    .endif
    ret
    endp

    assume rsi:nothing, rdi:nothing

;
; initialize a data item or struct member;
; - start_pos: contains tokenarray[] index [in/out]
; - tokenarray[]: token array
;
; - sym:
;   for data item:     label (may be NULL)
;   for struct member: field/member (is never NULL)
;
; - no_of_bytes: size of item in bytes
; - type_sym:
;   for data item:     if != NULL, item is a STRUCT/UNION/RECORD.
;   for struct member: if != NULL, item is a STRUCT/UNION/RECORD/TYPEDEF.
;
; - dup: array size if called by DUP operator, otherwise 1
; - inside_struct: TRUE=inside a STRUCT declaration
; - is_float: TRUE=item is float
; - first: TRUE=first item in a line
;
; the symbol will have its 'isarray' flag set if any of the following is true:
; 1. at least 2 items separated by a comma are used for initialization
; 2. the DUP operator occures
; 3. item size is 1 and a quoted string with len > 1 is used as initializer
;

data_item proc __ccall uses rsi rdi rbx start_pos:ptr int_t, tokenarray:token_t, sym:asym_t,
        no_of_bytes:uint_32, type_sym:asym_t, _dup:uint_32,
        inside_struct:int_t, is_float:int_t, first:int_t, _end:int_t

    .new i:int_t
    .new string_len:int_t
    .new orgdup:uint_32 ; v2.19
    .new total:uint_32 = 0
    .new initwarn:int_t = FALSE
    .new pchar:string_t
    .new tmp:int_t
    .new wcnt:int_t
    .new fixup_type:fixup_types
    .new fixp:ptr fixup
    .new opndx:expr

    .for ( orgdup = _dup : _dup : _dup-- )

        mov rcx,start_pos
        mov i,[rcx]
        imul ebx,eax,asm_tok
        add rbx,tokenarray

next_item:

        ; <--- continue scan if a comma has been detected
        ; since v1.94, the expression evaluator won't handle strings
        ; enclosed in <> or {}. That is, in previous versions syntax
        ; "mov eax,<1>" was accepted, now it's rejected.

        .if ( [rbx].token == T_STRING &&
            ( [rbx].string_delim == '<' || [rbx].string_delim == '{' ) )

            mov rsi,type_sym
            .if ( rsi )

                ; it's either a real data item - then inside_struct is FALSE -
                ; or a structure FIELD of arbitrary type.
                ;
                ; v2.10: regression in v2.09: alias types weren't skipped for
                ; InitStructuredVar()

                .while ( [rsi].asym.type )
                    mov rsi,[rsi].asym.type
                .endw
                mov type_sym,rsi
                .if ( inside_struct == FALSE )
                    .ifd ( InitStructuredVar( i, tokenarray, rsi, NULL, NULL ) == ERROR )
                        .return
                    .endif
                .else
                    ;
                    ; v2.09: emit a warning if a TYPEDEF member is a simple type,
                    ; but is initialized with a literal.
                    ; Note: Masm complains about such literals only if the struct
                    ; is instanced OR -Fl is set.
                    ; fixme: the best solution is to always set type_sym to NULL if
                    ; the type is a TYPEDEF. if the item is a struct member, then
                    ; sym is ALWAYS != NULL and the symbol's type can be gained from
                    ; there.
                    ; v2.10: aliases are now already skipped here ( see above ).
                    ; v2.19: added "&& orgdup == dup" to avoid warning being emitted multiple times.
                    ; v2.38.08: set to Masm error
                    ;
                    .if ( [rsi].asym.typekind == TYPE_TYPEDEF && Parse_Pass == PASS_1 && orgdup == _dup )
                        .if ( Options.write_listing )
                            asmerr( 2167, [rbx].tokpos )
                        .endif
                    .endif
                .endif

                inc total
                inc i
                jmp item_done
            .endif
        .endif

        mov rsi,CurrStruct
        .if ( rsi && [rsi].asym.typekind == TYPE_RECORD && [rbx].token == T_COLON )

            xor eax,eax
            .if ( [rbx-asm_tok].token == T_DIRECTIVE )
                mov eax,no_of_bytes
            .elseif ( first && i == 2 )
                mov rdx,type_sym
                .if ( rdx )
                    mov eax,[rdx].asym.total_size
                .endif
            .endif
            .if ( eax )
                mov rdx,sym ; v2.36.37 - added
                shl eax,3
                mov [rdx].asym.bitf_size,al
                mov [rdx].asym.crecord,1
            .endif

            inc i ; get width
            mov ecx,_end
            dec ecx
            .return .ifd ( EvalOperand( &i, tokenarray, ecx, &opndx, 0 ) == ERROR )
            .if ( opndx.kind != EXPR_CONST )
                .return asmerr( 2026 )
            .endif
            mov rdx,sym
            mov ecx,opndx.value
            .if ( [rdx].asym.crecord )
                movzx eax,[rdx].asym.bitf_size
            .else
                mov eax,64
                .if ( MODULE.Ofssize <= USE64 )
                    mov eax,32
                .endif
            .endif
            .if ( ecx == 0 )
                .return asmerr( 2172, [rbx-asm_tok*2].string_ptr )
            .elseif ( ecx > eax )
                .return asmerr( 2089, [rbx-asm_tok*2].string_ptr )
            .endif
            mov [rdx].asym.mem_type,MT_BITS
            mov al,[rsi].asym.bitf_offs
            add [rsi].asym.bitf_offs,cl
            mov [rdx].asym.bitf_offs,al
            mov [rdx].asym.bitf_bits,cl
            .if ( [rdx].asym.crecord )
                add al,cl
                .if ( al > [rdx].asym.bitf_size )
                    .return asmerr( 2089, [rbx-asm_tok*2].string_ptr )
                .endif
            .endif
            mov [rsi].asym.total_size,no_of_bytes
            imul ebx,i,asm_tok
            add rbx,tokenarray

            ; is there an initializer? ('=')

            .if ( [rbx].token == T_DIRECTIVE && [rbx].dirtype == DRT_EQUALSGN )

                inc i
                mov ecx,_end
                dec ecx
                .ifd ( EvalOperand( &i, tokenarray, ecx, &opndx, 0 ) == ERROR )
                    .return
                .endif
                mov  rdx,sym
                mov  [rdx].asym.h64_l,opndx.value
                mov  [rdx].asym.h64_h,opndx.hvalue
                mov  rax,[rbx+asm_tok].tokpos
                imul ebx,i,asm_tok
                add  rbx,tokenarray
                lea  rdi,[rdx].asym.ivalue
                mov  rcx,[rbx].tokpos
                sub  rcx,rax
                xchg rsi,rax
                rep  movsb
                mov  [rdi],cl
                mov  rsi,rax
            .endif
        .endif

        .if ( [rbx].token == T_QUESTION_MARK )
            mov opndx.kind,EXPR_EMPTY
        .else
            .ifd ( EvalOperand( &i, tokenarray, _end, &opndx, 0 ) == ERROR )
                .return
            .endif
            imul ebx,i,asm_tok
            add rbx,tokenarray
        .endif

        ; handle DUP operator

        .if ( [rbx].token == T_RES_ID && [rbx].tokval == T_DUP )

            ; v2.19: check for undefined symbol - may occur even if kind is EXPR_CONST; struct43.asm

            mov rcx,opndx.sym
            .if ( rcx && [rcx].asym.state == SYM_UNDEFINED )
                .return( asmerr( 2006, [rcx].asym.name ) )
            .endif
            .if ( opndx.kind != EXPR_CONST )
                .return( asmerr( 2026 ) )
            .endif

            ; max dup is 0x7fffffff
            ; v2.17: check high32(value)

            xor ecx,ecx
            .if ( ecx != opndx.hvalue )
                mov ecx,2156
            .elseif ( opndx.value < ecx )
                mov ecx,2092
            .endif
            .if ( ecx )
                .return( asmerr( ecx ) )
            .endif

            inc i
            add rbx,asm_tok
            .if( [rbx].token != T_OP_BRACKET )
                .return( asmerr( 2065, "(" ) )
            .endif
            inc i
            add rbx,asm_tok

            mov rax,sym
            .if ( rax )
                mov [rax].asym.isarray,1
            .endif

            .if ( opndx.value == 0 )
                mov ecx,1
                .for ( : [rbx].token != T_FINAL : i++, rbx += asm_tok )
                    .if ( [rbx].token == T_OP_BRACKET )
                        inc ecx;
                    .elseif ( [rbx].token == T_CL_BRACKET )
                        dec ecx
                    .endif
                     .break .if ( ecx == 0 )
                .endf
            .else
                .ifd ( data_item( &i, tokenarray, sym, no_of_bytes, type_sym,
                        opndx.uvalue, inside_struct, is_float, first, _end ) == ERROR )
                    .return
                .endif
                imul ebx,i,asm_tok
                add rbx,tokenarray
            .endif
            .if( [rbx].token != T_CL_BRACKET )
                .return( asmerr( 2065, ")" ) )
            .endif

            ; v2.09: SIZE and LENGTH actually don't return values for
            ; "first initializer, but the "first dimension" values
            ; v2.11: fixme: if the first dimension is 0 ( opndx.value == 0),
            ; Masm ignores the expression - may be a Masm bug!

            mov rcx,sym
            .if ( rcx && first && Parse_Pass == PASS_1 )

                mov eax,opndx.value
                mov [rcx].asym.first_length,eax
                mul no_of_bytes
                mov [rcx].asym.first_size,eax
                mov first,FALSE
            .endif

            inc i
            jmp item_done
        .endif

        ; a STRUCT/UNION/RECORD data item needs a literal as initializer

        mov rcx,type_sym
        .if( rcx )
            .while ( [rcx].asym.type )
                mov rcx,[rcx].asym.type
            .endw
            .if ( [rcx].asym.typekind != TYPE_TYPEDEF )
                .return( asmerr( 2179, [rcx].asym.name ) )
            .endif
        .endif

        ; handle '?'

        .if ( opndx.kind == EXPR_EMPTY && [rbx].token == T_QUESTION_MARK )
            mov opndx.uvalue,no_of_bytes

            ; tiny optimization for uninitialized arrays

            mov rcx,start_pos
            mov edx,i
            .if ( [rbx+asm_tok].token != T_COMMA && edx == [rcx] )
                mul _dup
                mov opndx.uvalue,eax
                add total,_dup
                mov _dup,1 ;; force loop exit
            .else
                inc total
            .endif
            .if ( inside_struct == FALSE )
                SetCurrOffset( CurrSeg, opndx.uvalue, TRUE, TRUE )
            .endif
            inc i
            jmp item_done
        .endif

        ; warn about initialized data in BSS/AT segments

        .if ( Parse_Pass == PASS_2 && inside_struct == FALSE && initwarn == FALSE )

            mov rcx,CurrSeg
            mov rcx,[rcx].asym.seginfo
            .if ( [rcx].seg_info.segtype == SEGTYPE_BSS ||
                  [rcx].seg_info.segtype == SEGTYPE_ABS )
                mov eax,4013
                .if ( [rcx].seg_info.segtype == SEGTYPE_BSS )
                    inc eax
                .endif
                asmerr( eax )
                mov initwarn,TRUE
            .endif
        .endif

        mov eax,opndx.kind
        .switch eax
        .case EXPR_EMPTY
            .if ( [rbx].token != T_FINAL )
                asmerr( 2008, [rbx].tokpos )
            .else
                asmerr( 2008, "" )
            .endif
            .return
        .case EXPR_FLOAT
            .if ( inside_struct == FALSE )
                output_float( &opndx, no_of_bytes )
            .endif
            inc total
            .endc
        .case EXPR_CONST
            .if ( is_float )
                .return( asmerr( 2187 ) )
            .endif

            ; a string returned by the evaluator (enclosed in quotes!)?

            .if ( opndx.quoted_string )

                mov rcx,opndx.quoted_string
                mov rsi,[rcx].asm_tok.string_ptr
                inc rsi
                mov rdi,sym

                mov string_len,[rcx].asm_tok.stringlen ;; this is the length without quotes

                ; v2.07: check for empty string for ALL types

                .if ( eax == 0 )
                    .if ( inside_struct == TRUE )

                        ; when the struct is declared, it's no error -
                        ; but won't be accepted when the struct is instanced.
                        ; v2.07: don't modify string_len! Instead
                        ; mark field as array!

                        mov [rdi].asym.isarray,1
                    .else
                        .return( asmerr( 2047 ) ) ;; MASM doesn't like ""
                    .endif
                .endif

                ; a string is only regarded as an array if item size is 1
                ; else it is regarded as ONE item

                .if ( no_of_bytes != 1 )
                    .if ( eax > no_of_bytes )

                        ; v2.22 - unicode
                        ; v2.23 - use L"Unicode"

                        .if ( inside_struct == TRUE || !( ( Options.strict_masm_compat == 0 ) &&
                              ( MODULE.wstring || MODULE.LStringUsed ) && no_of_bytes == 2 ) )

                            .return( asmerr( 2071 ) )
                        .endif
                    .endif
                .endif

                .if ( rdi && Parse_Pass == PASS_1 && eax > 0 )
                    inc total
                    xor ecx,ecx
                    .if ( no_of_bytes == 1 && eax > 1 )
                        inc ecx
                    .elseif ( ( Options.strict_masm_compat == 0 ) &&
                              ( MODULE.wstring || MODULE.LStringUsed ) &&
                              no_of_bytes == 2 && eax > 1 )
                        mov ecx,2
                    .endif
                    .if ecx
                        dec eax
                        add total,eax
                        mov [rdi].asym.isarray,1 ; v2.07: added
                        .if ( first )
                            mov [rdi].asym.first_length,1
                            mov [rdi].asym.first_size,ecx
                            mov first,FALSE ; avoid to touch first_xxx fields below
                        .endif
                    .endif
                .endif

                .if ( inside_struct == FALSE )

                    ; anything bigger than a byte must be stored in little-endian
                    ; format -- LSB first
                    ; v2.22 - unicode
                    ; v2.23 - use L"Unicode"

                    .if ( Options.strict_masm_compat == 0 && ( MODULE.wstring || MODULE.LStringUsed ) &&
                            string_len > 1 && no_of_bytes == 2 )
                        xor edi,edi
ifndef __UNIX__
                        ;; v2.41 - default to UTF8
                        .if ( MODULE.codepage != 65001 ) ; CP_UTF8
                            mov ecx,string_len
                            lea ecx,[rcx+rcx+8]
                            mov rdi,alloca(ecx)
                            ;; v2.24 - Unicode CodePage
                            .if ( MultiByteToWideChar( MODULE.codepage, 0,
                                    rsi, string_len, rdi, string_len ) )
                                add eax,eax
                                OutputBytes( rdi, eax, NULL )
                            .else
                                xor edi,edi
                            .endif
                        .endif
endif
                        .if ( rdi == NULL )
                            mov edi,string_len
                            .whiles ( edi > 0 )
                                movzx eax,byte ptr [rsi]
                                .if ( eax > 0xBF && eax < 0xF8 )
                                    .if ( eax < 0xE0 )
                                        and     eax,0x1F ; C0 and C1
                                        shl     eax,6
                                        movzx   edx,byte ptr [rsi+1]
                                        and     edx,0x3F
                                        or      eax,edx
                                        mov     ecx,2
                                    .elseif ( eax < 0xF0 )
                                        and     eax,0x0F
                                        shl     eax,12
                                        movzx   ecx,byte ptr [rsi+1]
                                        and     ecx,0x3F
                                        shl     ecx,6
                                        or      eax,ecx
                                        movzx   edx,byte ptr [rsi+2]
                                        and     edx,0x3F
                                        or      eax,edx
                                        mov     ecx,3
                                    .else
                                        and     eax,0x07 ; F5 to F7
                                        shl     eax,18
                                        movzx   ecx,byte ptr [rsi+1]
                                        and     ecx,0x3F
                                        shl     ecx,12
                                        or      eax,ecx
                                        movzx   ecx,byte ptr [rsi+2]
                                        and     ecx,0x3F
                                        shl     ecx,6
                                        or      eax,ecx
                                        movzx   ecx,byte ptr [rsi+3]
                                        and     ecx,0x3F
                                        or      eax,ecx
                                        mov     ecx,4
                                    .endif
                                .else
                                    and eax,0x7F ; F8 to FF
                                    mov ecx,1
                                .endif
                                add rsi,rcx
                                sub edi,ecx
                                ; v2.41 - handle High/Low surrogate for 2 word's
                                .if ( eax >= 0x10000 )
                                    sub eax,0x10000
                                    mov tmp,eax
                                    shr eax,10
                                    add eax,0xD800      ; High surrogate
                                    mov byte ptr tmp,ah
                                    movzx ecx,al
                                    FillDataBytes( cl, 1 )
                                    movzx ecx,byte ptr tmp
                                    FillDataBytes( cl, 1 )
                                    mov eax,tmp
                                    shr eax,16
                                    and eax,0x3FF
                                    add eax,0xDC00      ; Low surrogate
                                .endif
                                mov tmp,eax
                                movzx ecx,al
                                FillDataBytes( cl, 1 )
                                movzx ecx,byte ptr tmp[1]
                                FillDataBytes( cl, 1 )
                            .endw
                        .endif
                    .else
                        .if ( string_len > 1 && no_of_bytes > 1 )
                            mov rsi,little_endian( rsi, string_len )
                        .endif
                        OutputDataBytes( rsi, string_len )
                    .endif
                    .if ( no_of_bytes > string_len )
                        mov eax,no_of_bytes
                        sub eax,string_len
                        FillDataBytes( 0, eax )
                    .endif
                .endif
            .else

                ; it's NOT a string

                .if ( inside_struct == FALSE )

                    ; the evaluator cannot handle types with size > 16.
                    ; so if a (simple) type is larger ( YMMWORD? ),
                    ; clear anything which is above.

                    .if ( no_of_bytes > 16 )
                        OutputDataBytes( &opndx.chararray, 16 )
                        mov ecx,0xFF
                        .if ( opndx.chararray[15] < 0x80 )
                            xor ecx,ecx
                        .endif
                        mov edx,no_of_bytes
                        sub edx,16
                        FillDataBytes( cl, edx )
                    .else
                        .if ( no_of_bytes > sizeof( int_64 ) )
                            ;; set __int128 to negative
                            xor eax,eax
                            .if ( opndx.negative && opndx.chararray[7] & 0x80 && opndx.h64_l == eax && opndx.h64_h == eax )
                                dec eax
                                mov opndx.h64_l,eax
                                mov opndx.h64_h,eax
                            .endif
                        .endif
                        OutputDataBytes( &opndx.chararray, no_of_bytes )

                        ; check that there's no significant data left
                        ; which hasn't been emitted.

                        .if ( no_of_bytes <= sizeof( int_64 ) )
                            mov eax,0xFF
                            .if ( opndx.chararray[7] < 0x80 )
                                xor eax,eax
                            .endif
                            lea rdi,opndx.chararray
                            mov ecx,no_of_bytes
                            rep stosb
                            mov eax,opndx.l64_l
                            mov edx,opndx.l64_h
                            .if ( ( eax || edx ) && eax != -1 && edx != -1 )
                                .return( asmerr( 2071 ) )
                            .endif
                        .elseif ( no_of_bytes == 10 )
                            .if ( ( opndx.h64_h != 0 || opndx.h64_l > 0xffff ) &&
                                  opndx.h64_h <= -1 && opndx.h64_l < -0xffff )

                                .return( asmerr( 2071 ) )
                            .endif
                        .endif
                    .endif
                .endif
                inc total
            .endif
            .endc
        .case EXPR_ADDR

            ; since a fixup will be created, 8 bytes is max.
            ; there's no way to define an initialized tbyte "far64" address,
            ; because there's no fixup available for the selector part.

            .if ( no_of_bytes > sizeof(uint_64) )
                AsmerrSymName( 2104, sym )
                .endc
            .endif

            ; indirect addressing (incl. stack variables) is invalid

            .if ( opndx.indirect )
                asmerr( 2032 )
                .endc
            .endif
            .if ( MODULE.Ofssize != USE64 )
                .if ( opndx.hvalue && ( opndx.hvalue != -1 || opndx.value >= 0 ) )
                    .return EmitConstError()
                .endif
            .endif

            .if ( is_float )
                asmerr( 2187 )
                .endc
            .endif

            inc total

            ; for STRUCT fields, don't emit anything!

            .endc .if ( inside_struct == TRUE )

            ; determine what type of fixup is to be created

            mov eax,opndx.inst
            xor edi,edi
            mov rsi,opndx.sym
            .switch eax
            .case T_SEG
                .if ( no_of_bytes < 2 )
                    asmerr( 2071 )
                .endif
                mov edi,FIX_SEG
                .endc
            .case T_OFFSET
                mov eax,no_of_bytes
                .switch eax
                .case 1
                    ; forward reference?
                    .if ( Parse_Pass == PASS_1 && rsi && [rsi].asym.state == SYM_UNDEFINED )
                        mov edi,FIX_VOID ; v2.10: was regression in v2.09
                    .else
                        asmerr( 2071 )
                        mov edi,FIX_OFF8
                    .endif
                    .endc
                .case 2
                    mov edi,FIX_OFF16
                    ; v2.19: check if offset size is > 16
                    ; v2.20: skip error if offset size is EMPTY
                    .if ( rsi )
                        GetSymOfssize( rsi )
                        .if ( eax != USE_EMPTY && eax > USE16 )
                            asmerr( 2071 )
                        .endif
                    .endif
                    .endc
                .case 8
                    .if ( MODULE.Ofssize == USE64 )
                        mov edi,FIX_OFF64
                        .endc
                    .endif
                .default
                    mov edi,FIX_OFF32
                    .if ( rsi )
                        .if ( GetSymOfssize(rsi) == USE16 )
                            mov edi,FIX_OFF16
                        .endif
                    .endif
                    .endc
                .endsw
                .endc
            .case T_IMAGEREL
                .if ( no_of_bytes < sizeof(uint_32) )
                    asmerr( 2071 )
                .endif
                mov edi,FIX_OFF32_IMGREL
                .endc
            .case T_SECTIONREL
                .if ( no_of_bytes < sizeof(uint_32) )
                    asmerr( 2071 )
                .endif
                mov edi,FIX_OFF32_SECREL
                .endc
            .case T_LOW
            .case T_LOWBYTE
                mov edi,FIX_OFF8    ; OMF, BIN + GNU-ELF only
                .endc
            .case T_HIGH
            .case T_HIGHBYTE
                mov edi,FIX_HIBYTE  ; OMF only
                .endc
            .case T_LOWWORD
                mov edi,FIX_OFF16
                .if ( no_of_bytes < 2 )
                    asmerr( 2071 )
                .endif
                .endc
            .case T_HIGH32
                ; no break
            .case T_HIGHWORD
                mov edi,FIX_VOID
                asmerr( 2026 )
                .endc
            .case T_LOW32
                mov edi,FIX_OFF32
                .if ( no_of_bytes < 4 )
                    asmerr( 2071 )
                .endif
                .endc
            .default
                ; size < 2 can work with T_LOW|T_HIGH operator only
                .if ( no_of_bytes < 2 )
                    .if ( Parse_Pass == PASS_1 && rsi && [rsi].asym.state == SYM_UNDEFINED )
                        ; forward reference?
                    .else
                        .if ( rsi && [rsi].asym.state == SYM_EXTERNAL && opndx.is_abs )
                        .elseif ( MODULE.fctype == FCT_ELF64 )
                            ; v2.37.63: db label - $
                        .else
                            asmerr( 2071 )
                        .endif
                        mov edi,FIX_OFF8
                       .endc
                    .endif
                .endif

                ; if the symbol references a segment or group,
                ; then generate a segment fixup.

                .if ( rsi && ( [rsi].asym.state == SYM_SEG || [rsi].asym.state == SYM_GRP ) )
                    mov edi,FIX_SEG
                   .endc
                .endif
                .switch ( no_of_bytes )
                .case 2

                    ; accept "near16" override, else complain
                    ; if symbol's offset is 32bit

                    .if ( opndx.explicit )
                        SizeFromMemtype( opndx.mem_type, opndx.Ofssize, opndx.type )
                        .if ( eax > no_of_bytes )
                            asmerr( 2071 )
                        .endif
                    .elseif ( rsi && [rsi].asym.state == SYM_EXTERNAL && opndx.is_abs )
                    .elseif ( rsi && [rsi].asym.state != SYM_UNDEFINED )
                        .if ( MODULE.fctype != FCT_ELF64 ) ; v2.37.63: dw label - $
                            .if ( GetSymOfssize( rsi ) > USE16 )
                                asmerr( 2071 )
                            .endif
                        .endif
                    .endif
                    mov edi,FIX_OFF16
                    .endc
                .case 4

                    ; masm generates:
                    ; off32 if curr segment is 32bit,
                    ; ptr16 if curr segment is 16bit,
                    ; and ignores type overrides.
                    ; if it's a NEAR external, size is 16, and
                    ; format isn't OMF, error 'symbol type conflict'
                    ; is displayed

                    .if ( opndx.explicit )
                        .if ( opndx.mem_type == MT_FAR )
                            .if ( opndx.Ofssize != USE_EMPTY && opndx.Ofssize != USE16 )
                                asmerr( 2071 )
                            .endif
                            mov edi,FIX_PTR16
                        .elseif ( opndx.mem_type == MT_NEAR )
                            mov edi,FIX_OFF32
                            .if ( opndx.Ofssize == USE16 )
                                mov edi,FIX_OFF16
                            .elseif ( rsi )
                                .if ( GetSymOfssize( rsi ) == USE16 )
                                    mov edi,FIX_OFF16
                                .endif
                            .endif
                        .endif
                    .else

                        ; what's done if code size is 16 is Masm-compatible.
                        ; It's not very smart, however.
                        ; A better strategy is to choose fixup type depending
                        ; on the symbol's offset size.

                        .if ( MODULE.Ofssize == USE16 )
                            .if ( opndx.mem_type == MT_NEAR &&
                                ( Options.output_format == OFORMAT_COFF ||
                                  Options.output_format == OFORMAT_ELF ) )
                                mov edi,FIX_OFF16
                                AsmerrSymName( 2004, sym )
                            .else
                                mov edi,FIX_PTR16
                            .endif
                        .else
                            mov edi,FIX_OFF32
                        .endif
                    .endif
                    .endc
                .case 6

                    ; Masm generates a PTR32 fixup in OMF!
                    ; and a DIR32 fixup in COFF.

                    ; COFF/ELF has no far fixups

                    .if ( Options.output_format == OFORMAT_COFF ||
                          Options.output_format == OFORMAT_ELF )
                        mov edi,FIX_OFF32
                    .else
                        mov edi,FIX_PTR32
                    .endif
                    .endc
                .default

                    ; Masm generates
                    ; off32 if curr segment is 32bit
                    ; ptr16 if curr segment is 16bit
                    ; JWasm additionally accepts a FAR32 PTR override
                    ; and generates a ptr32 fixup then

                    .if ( opndx.explicit && opndx.mem_type == MT_FAR &&
                          opndx.Ofssize == USE32 )
                        mov edi,FIX_PTR32
                    .elseif( MODULE.Ofssize == USE32 )
                        mov edi,FIX_OFF32
                    .elseif( MODULE.Ofssize == USE64 )
                        mov edi,FIX_OFF64
                    .else
                        mov edi,FIX_PTR16
                    .endif
                .endsw
                .endc
            .endsw
            mov fixup_type,edi

            ; v2.07: fixup type check moved here

            mov eax,1
            mov ecx,edi
            shl eax,cl
            mov rcx,MODULE.fmtopt
            movzx edx,[rcx].format_options.invalid_fixup_type
            .if ( eax & edx )
                 lea rdx,@CStr("")
                 .if rsi
                    mov rdx,[rsi].asym.name
                 .endif
                .return( asmerr( 3001, &[rcx].format_options.formatname, rdx ) )
            .endif
            xor eax,eax
            .if ( write_to_file )

                ; there might be a segment override:
                ; a segment, a group or a segment register.
                ; Init var SegOverride, it's used inside set_frame()

                mov SegOverride,NULL
                segm_override( &opndx, NULL )

                ; set global vars Frame and Frame_Datum
                ; opndx.sym may be NULL, then SegOverride is set.

                .if ( MODULE.offsettype == OT_SEGMENT &&
                    ( opndx.inst == T_OFFSET || opndx.inst == T_SEG ))
                    set_frame2( opndx.sym )
                .else
                    set_frame( opndx.sym )
                .endif
                ; uses Frame and Frame_Datum
                CreateFixup( opndx.sym, fixup_type, OPTJ_NONE )
                .if ( opndx.curpc_used && [rax].fixup.def_seg )
                    mov [rax].fixup.curpc_used,1
                .endif
            .endif
            OutputBytes( &opndx.value, no_of_bytes, rax )
            .endc
        .case EXPR_REG
            asmerr( 2032 )
            .endc
        .default ; unknown opndx.kind, shouldn't happen
            .return( asmerr( 2008, "" ) )
        .endsw

item_done:

        mov rcx,sym
        .if ( rcx && first && Parse_Pass == PASS_1 )
            mov eax,total
            mov [rcx].asym.first_length,eax
            mul no_of_bytes
            mov [rcx].asym.first_size,eax
        .endif
        imul ebx,i,asm_tok
        add rbx,tokenarray

        .if ( i < _end && [rbx].token == T_COMMA )
            inc i
            add rbx,asm_tok
            .if ( [rbx].token != T_FINAL && [rbx].token != T_CL_BRACKET )
                mov first,FALSE
                .if ( rcx )
                    mov [rcx].asym.isarray,1
                .endif
                jmp next_item
            .endif
        .endif
    .endf
    mov rcx,sym
    .if ( rcx && Parse_Pass == PASS_1 )
        mov eax,total
        add [rcx].asym.total_length,eax
        mul no_of_bytes
        add [rcx].asym.total_size,eax
    .endif
    mov rcx,start_pos
    mov [rcx],i
    .return( NOT_ERROR )
    endp


checktypes proc __ccall sym:asym_t, mem_type:byte, type_sym:asym_t

    ; for EXTERNDEF, check type changes

    ldr rcx,sym
    mov al,[rcx].asym.mem_type
    .if ( al != MT_EMPTY )

        ; skip alias types

        mov ah,mem_type
        mov rdx,type_sym
        .while ( ah == MT_TYPE )
            mov ah,[rdx].asym.mem_type
            mov rdx,[rdx].asym.type
        .endw
        mov rdx,rcx
        .while ( al == MT_TYPE )
            mov al,[rdx].asym.mem_type
            mov rdx,[rdx].asym.type
        .endw
        .if ( al != ah )
            .return( asmerr( 2004, [rcx].asym.name ) )
        .endif
    .endif
    .return( NOT_ERROR )
    endp


;
; parse data definition line. Syntax:
; [label] directive|simple type|arbitrary type initializer [,...]
; - directive: DB, DW, ...
; - simple type: BYTE, WORD, ...
; - arbitrary type: struct, union, typedef or record name
; arguments:
; i: index of directive or type
; type_sym: userdef type or NULL
;

    option proc:public

data_dir proc __ccall uses rsi rdi rbx i:int_t, tokenarray:token_t, type_sym:asym_t

   .new no_of_bytes:uint_32
   .new old_offset:uint_32
   .new currofs:uint_32 ;; for LST output
   .new mem_type:byte
   .new is_float:int_t = FALSE
   .new o:int_t, idx:int_t
   .new name:string_t
   .new type[256]:char_t

    imul ebx,i,asm_tok
    add rbx,tokenarray

    ; v2.05: the previous test in parser.c wasn't fool-proved

    .if ( i > 1 && MODULE.m510 == FALSE )
        .return( asmerr( 2008, [rbx].string_ptr ) )
    .endif
    .if ( [rbx+asm_tok].token == T_FINAL )
        .return( asmerr( 2008, [rbx].tokpos ) )
    .endif

    mov o,1
    .if ( [rbx].token == T_BINARY_OPERATOR )

        mov esi,i
        tstrcpy( &type, "ptr?" )
        .if ( [rbx+asm_tok].token != T_QUESTION_MARK && [rbx+asm_tok].token != T_NUM )
            inc o
            inc i
            add rbx,asm_tok
            .if ( [rbx].token == T_BINARY_OPERATOR )
                tstrcat( &type, "ptr?" )
                .if ( [rbx+asm_tok].token != T_QUESTION_MARK &&
                      [rbx+asm_tok].token != T_NUM )
                    inc i
                    inc o
                    add rbx,asm_tok
                .endif
            .endif
            .if ( [rbx].token != T_QUESTION_MARK &&
                  [rbx].token != T_NUM )
                tstrcat( &type, [rbx].string_ptr )
            .endif
        .endif
        .ifd ( CreateType( esi, tokenarray, &type, &type_sym ) == ERROR )
            .return
        .endif
    .endif

    ; set values for mem_type and no_of_bytes

    mov rsi,type_sym
    .if ( rsi )

        ; if the parser found a TYPE id, type_sym is != NULL

        mov mem_type,MT_TYPE
        mov rdi,[rsi].asym.structinfo
        .if ( [rsi].asym.typekind != TYPE_TYPEDEF &&
             ( [rsi].asym.total_size == 0 || [rdi].struct_info.OrgInside ) )
            .return( asmerr( 2159 ) )
        .endif

        ; v2.09: expand literals inside <> or {}.
        ; Previously this was done inside InitStructuredVar()

        .if ( Parse_Pass == PASS_1 || UseSavedState == FALSE )

            mov ecx,i
            inc ecx
            ExpandLiterals( ecx, tokenarray )
        .endif

        mov no_of_bytes,[rsi].asym.total_size
        .if ( no_of_bytes == 0 )

            ; a void type is not valid

            .if ( [rsi].asym.typekind == TYPE_TYPEDEF )
                .return( asmerr( 2004, [rsi].asym.name ) )
            .endif
        .endif

    .else

        ; it's either a predefined type or a data directive. For types, the index
        ; into the simpletype table is in <bytval>, for data directives
        ; the index is found in <sflags>.
        ; v2.06: SimpleType is obsolete. Use token index directly!

        mov eax,[rbx].tokval
        .if ( [rbx].token == T_STYPE )
        .elseif ( [rbx].token == T_DIRECTIVE && ( [rbx].dirtype == DRT_DATADIR ) )
            mov eax,GetSflagsSp( eax )
        .else
            .return( asmerr( 2004, [rbx].string_ptr ) )
        .endif
        mov mem_type,GetMemtypeSp( eax )

        ; types NEAR[16|32], FAR[16|32] and PROC are invalid here

        mov ecx,eax
        and ecx,MT_SPECIAL_MASK
        .if ( cl == MT_ADDRESS )
            .return( asmerr( 2008, [rbx].string_ptr ) )
        .endif
        .if ( eax & MT_FLOAT )
            mov is_float,TRUE
        .endif
        and eax,MT_SIZE_MASK
        inc eax
        mov no_of_bytes,eax
    .endif

    ; if i == 1, there's a (data) label at pos 0.
    ; note: if -Zm is set, a code label may be at pos 0, and i is 2 then.

    mov rdx,tokenarray
    mov rcx,[rdx].asm_tok.string_ptr
    .if ( i != o )
        xor ecx,ecx
    .endif
    mov name,rcx
    xor esi,esi

    ; in a struct declaration?

    .if ( CurrStruct )

        ; structure parsing is done in the first pass only

        .if ( Parse_Pass == PASS_1 )

            mov rsi,CreateStructField( i, tokenarray, name, mem_type, type_sym, no_of_bytes )
            .if ( rax == NULL )
                .return( ERROR )
            .endif
            .if ( StoreState )
                FStoreLine(0)
            .endif
            mov currofs,[rsi].asym.offs
            mov [rsi].asym.isdata,1 ; 'first_size' is valid

        .else ; v2.04: else branch added

            mov rdx,CurrStruct
            mov rdi,[rdx].asym.structinfo
            mov rsi,[rdi].struct_info.tail
            mov currofs,[rsi].asym.offs
            mov [rdi].struct_info.tail,[rsi].asym.next
        .endif

    .else

        .if ( CurrSeg == NULL )
            .return( asmerr( 2034 ) )
        .endif

        FStoreLine(0)

        .if ( MODULE.CommentDataInCode )
            omf_OutSelect( TRUE )
        .endif

        .if ( MODULE.list )
            mov currofs,GetCurrOffset()
        .endif

        ; is a label accociated with the data definition?

        .if ( name )

            ; get/create the label.

            mov name,NameSpace(name, name)
            mov rsi,SymLookup( name )
            .if ( Parse_Pass == PASS_1 )

                .if ( [rsi].asym.state == SYM_EXTERNAL &&
                      [rsi].asym.weak &&
                      !( [rsi].asym.isproc ) ) ;; EXTERNDEF?
                    checktypes( rsi, mem_type, type_sym )
                    sym_ext2int( rsi )
                    mov [rsi].asym.total_size,0
                    mov [rsi].asym.total_length,0
                    mov [rsi].asym.first_length,0

                .elseif ( [rsi].asym.state == SYM_UNDEFINED )

                    sym_remove_table( &SymTables[TAB_UNDEF], rsi )
                    mov [rsi].asym.state,SYM_INTERNAL

                    ; v2.11: Set the symbol's langtype. It may have been set
                    ; by a PUBLIC directive, so take care not to overwrite it.
                    ; Problem: Masm doesn't do this - might be a bug.

                    .if ( [rsi].asym.langtype == LANG_NONE )
                        mov [rsi].asym.langtype,MODULE.langtype
                    .endif
                .elseif ( [rsi].asym.state == SYM_INTERNAL)

                    ; accept a symbol "redefinition" if addresses and types
                    ; do match.

                    mov ecx,GetCurrOffset()
                    .if ( [rsi].asym.segm != CurrSeg ||
                          [rsi].asym.offs != ecx )
                        .return( asmerr(2005, name ) )
                    .endif

                    ; check for symbol type conflict

                    .ifd ( checktypes( rsi, mem_type, type_sym ) == ERROR )
                        .return( ERROR )
                    .endif

                    ; v2.09: reset size and length ( might have been set by LABEL directive )

                    mov [rsi].asym.total_size,0
                    mov [rsi].asym.total_length,0
                    jmp label_defined ; don't relink the label

                .else
                    .return( asmerr( 2005, [rsi].asym.name ) )
                .endif

                ; add the label to the linked list attached to curr segment
                ; this allows to reduce the number of passes (see Fixup.c)

                mov rcx,CurrSeg
                mov rdx,[rcx].asym.seginfo
                mov rax,[rdx].seg_info.label_list
                mov [rsi].asym.next,rax
                mov [rdx].seg_info.label_list,rsi
            .else
                mov old_offset,[rsi].asym.offs
            .endif

        label_defined:

            SetSymSegOfs( rsi )
            mov [rsi].asym.isdefined,1
            mov [rsi].asym.isdata,1
            mov [rsi].asym.mem_type,mem_type
            mov [rsi].asym.type,type_sym

            ; backpatch for data items? Yes, if the item is defined
            ; in a code segment then its offset may change!

            .if ( Parse_Pass == PASS_1 )
                BackPatch( rsi )
            .elseif ( [rsi].asym.offs != old_offset )
                mov MODULE.PhaseError,TRUE
            .endif
        .endif

        mov rdi,type_sym
        .if ( rdi )
            .while ( [rdi].asym.mem_type == MT_TYPE )
                mov rdi,[rdi].asym.type
            .endw

            ; if it is just a type alias, skip the arbitrary type

            .if ( [rdi].asym.typekind == TYPE_TYPEDEF )
                mov type_sym,NULL
            .endif
        .endif
    .endif
    inc i
    xor ecx,ecx
    cmp rcx,CurrStruct
    setnz cl
    .ifd ( data_item( &i, tokenarray, rsi, no_of_bytes, type_sym, 1, ecx,
            is_float, TRUE, TokenCount ) == ERROR )
        .return
    .endif
    imul ebx,i,asm_tok
    add rbx,tokenarray
    .if ( [rbx].token != T_FINAL )
        .return( asmerr(2008, [rbx].tokpos ) )
    .endif

    ; v2.06: update struct size after ALL items have been processed

    .if ( CurrStruct )
        UpdateStructSize( rsi )
    .endif
    .if ( MODULE.list )
        mov ecx,LSTTYPE_DATA
        .if ( CurrStruct )
            mov ecx,LSTTYPE_STRUCT
        .endif
        LstWrite( ecx, currofs, rsi )
    .endif
    .return( NOT_ERROR )
    endp

    end
