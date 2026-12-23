; TOKENIZE.ASM--
;
; Copyright (c) The Asmc Contributors. All rights reserved.
; Consult your license regarding permissions and restrictions.
;

include asmc.inc
include parser.inc
include reswords.inc
include operands.inc
include input.inc
include tokenize.inc
include condasm.inc
include assume.inc
include fastpass.inc

ifndef DOTNAMEX ; v2.08: added
; set DOTNAMEX to 1 if support for Intel C++ generated assembly code
; is to be enabled.
;
define DOTNAMEX 0
endif

define B <byte ptr>

externdef CurrEnum:asym_t

.data

;tokarray  token_t 0
;
; strings for token 0x28 - 0x2F
;
stokstr1    dw '(',')','*','+',',','-','.','/'
;
; strings for token 0x5B - 0x5D
;
stokstr2    dw '[',0,']'

__equ       db '=',0
__dcolon    db ':'
__colon     db ':',0
__amp       db '&',0
__percent   db '%',0
__quest     db '?',0
__null      db 0

    .code

    option  proc:private

    .pragma warning( disable: 6004 )

    assume  rcx:token_t

IsMultiLine proc fastcall tokenarray:token_t
    ;
    ; test line concatenation if last token is a comma.
    ; dont concat EQU, macro invocations or
    ; - ECHO
    ; - FORC/IRPC (v2.0)
    ; - INCLUDE (v2.8)
    ; lines!
    ; v2.05: don't concat if line's an instruction.
    ;
    .if ( [rcx+asm_tok].token == T_DIRECTIVE && [rcx+asm_tok].tokval == T_EQU )
        .return( 0 )
    .endif
    .if ( [rcx+asm_tok].token == T_COLON )
        add rcx,asm_tok * 2
    .endif
    movzx eax,[rcx].token
    .switch eax
    .case T_DIRECTIVE
        mov ecx,[rcx].tokval
        .switch ecx
        .case T_ECHO
        .case T_INCLUDE
        .case T_FORC
        .case T_IRPC
            .return( 0 )
        .endsw
        .endc
    .case T_INSTRUCTION
        .return( 0 )
    .case T_ID
        .if ( CurrEnum )
            .return( 0 )
        .endif
        ; don't concat macros
        .if SymFindID( rcx )
            .if ( [rax].asym.state == SYM_MACRO && !( [rax].asym.multiline ) )
                .return( 0 )
            .endif
        .endif
    .endsw
    .return( 1 )
    endp


    assume rcx:nothing, rbx:ptr line_status

ConcatLine proc __ccall uses rsi rdi rbx src:string_t, cnt:int_t, o:string_t, ls:ptr line_status

    ldr rsi,src
    ldr rdi,o
    ldr rbx,ls

    tstrstart( &[rsi+1] )
    .if ( ecx && ecx != ';' )
        .return( EMPTY )
    .endif
    .if ( GetTextLine( rdi ) == NULL )
        .return( EMPTY )
    .endif
    mov rdi,tstrstart( rdi )
    tstrlen( rdi )
    .if ( cnt == 0 )
        mov byte ptr [rsi],' '
        inc rsi
    .endif
    mov rcx,rsi
    sub rcx,[rbx].start
    add ecx,eax
    .if ( ecx >= MaxLineLength  )
        asmerr( 2039 )
        mov rcx,rsi
        sub rcx,[rbx].start
        inc ecx
        mov eax,MaxLineLength
        sub eax,ecx
        mov byte ptr [rdi+rax],0
    .endif
    lea  ecx,[rax+1]
    xchg rsi,rdi
    rep  movsb
    .return( NOT_ERROR )
    endp


    assume rbx:token_t, rdx:ptr line_status

get_string proc fastcall uses rsi rdi rbx buf:token_t, _p:ptr line_status

   .new symbol_c:   char_t
   .new symbol_o:   char_t
   .new delim:      char_t
   .new level:      uint_t
   .new tdst:       string_t
   .new tsrc:       string_t
   .new tcount:     uint_t
   .new maxlen:     uint_t
   .new maxl_1:     uint_t
   .new p:          ptr line_status = rdx

    mov     rbx,rcx
    mov     rsi,[rdx].input
    mov     rdi,[rdx].output
    movzx   eax,B[rsi]
    mov     symbol_o,al
    xor     ecx,ecx

    .switch eax
    .case '"'
    .case 27h
        mov ecx,MaxLineLength
        sub ecx,32
        mov maxlen,ecx
        xor ecx,ecx
        mov [rbx].string_delim,al
        mov ah,al
        movsb
        .repeat
            mov al,[rsi]
            .switch
            .case !al
                ;
                ; missing terminating quote, change to undelimited string
                ;
                mov [rbx].string_delim,al
                inc ecx ; count the first quote
                .break
            .case ( ax == '""' && [rdx].cstring ) ; case \" ?
                .if ( B[rsi-1] == BSLASH && ( word ptr [rsi-3] == '\\' || B[rsi-2] != BSLASH ) )

                    ; case \\"
                    ; case \\\"

                    stosb
                    inc rsi
                    inc ecx
                   .endc
                .endif
                lea rax,[rsi+1]
                .while ( B[rax] == ' ' || B[rax] == 9 )
                    add rax,1
                .endw
                .if ( B[rax] == '"' )
                    ;
                    ; "string1" "string2"
                    ;
                    lea rsi,[rax+1]
                    mov eax,'""'
                   .endc
                .endif
                mov eax,'""'
            .case ( al == ah ) ; another quote?
                stosb
                inc rsi
                .break .if ( [rsi] != al ) ; exit loop
                dec rdi
            .default
                mov [rdi],al
                inc rdi
                inc rsi
                inc ecx
               .endc
            .endsw
        .until ecx >= maxlen
        ;
        ; end of string marker is the same
        ;
        .endc
    .case '{'
        test [rdx].flags,TOK_NOCURLBRACES
        jnz default
        mov symbol_c,'}'
    .case '<'
        mov [rbx].string_delim,al
        mov level,ecx
        .if ( al == '<' )
            mov symbol_c,'>'
        .endif
        inc rsi
continue:
        mov eax,MaxLineLength
        sub eax,32
        mov maxlen,eax
        dec eax
        mov maxl_1,eax
        .while ( ecx < maxlen )
            mov ax,[rsi]
            .switch
            .case al == symbol_o ; < or { ?
                inc level
               .endc
            .case al == symbol_c ; > or } ?
                .if ( level )
                    dec level
                .else
                    ;
                    ; store the string delimiter unless it is <>
                    ; v2.08: don't store delimiters for {}-literals
                    ;
                    inc rsi
                   .break ; exit loop
                .endif
                .endc
            .case ( ( al == '"' || al == 27h ) && !( [rdx].flags2 & DF_STRPARM ) )
                ;
                ; a " or ' inside a <>/{} string? Since it's not a must that
                ; [double-]quotes are paired in a literal it must be done
                ; directive-dependant!
                ; see: IFIDN <">,<">
                ;
                mov delim,al
                movsb
                inc ecx
                mov tdst,rdi
                mov tsrc,rsi
                mov tcount,ecx
                mov ax,[rsi]
                .while ( al != delim && al && ecx < maxl_1 )
                    .if ( symbol_o == '<' && al == '!' && ah )
                        inc rsi
                    .endif
                    movsb
                    inc ecx
                    mov ax,[rsi]
                .endw
                .if ( al != delim )
                    mov rsi,tsrc
                    mov rdi,tdst
                    mov ecx,tcount
                   .continue
                .endif
               .endc
            .case ( al == '!' && symbol_o == '<' && ah )
                ;
                ; handle literal-character operator '!'.
                ; it makes the next char to enter the literal uninterpreted.
                ;
                ; v2.09: don't store the '!'
                ;
                inc rsi
               .endc
            .case ( al == BSLASH )
                mov tcount,ecx
                ConcatLine( rsi, ecx, rdi, rdx )
                mov ecx,tcount
                mov rdx,p
                .if ( eax != EMPTY )
                    or [rdx].flags3,TF3_ISCONCAT
                   .continue
                .endif
                .endc
            .case ( !al || ( al == ';' && symbol_o == '{' ) )
                .if ( [rdx].flags == TOK_DEFAULT && !( [rdx].flags2 & DF_NOCONCAT ) )

                    ; if last nonspace character was a comma
                    ; get next line and continue string scan

                    mov tdst,rdi
                    mov tcount,ecx
                    .if ( ( al == 0 || al == ';' ) && symbol_o == '{' )
                        mov eax,1
                    .else
                        dec rdi
                        .while ( islspace( [rdi] ) )
                            .break .if ( rdi <= [rdx].output )
                            dec rdi
                        .endw
                        cmp al,','
                        mov al,0
                        setz al
                    .endif
                    .if ( eax )
                        mov edi,tstrlen( [rdx].output )
                        mov rdx,p
                        add edi,size_t
                        and edi,-size_t
                        add rdi,[rdx].output

                        ; name proto ... {
                        ; type::name proto ... {

                        mov rcx,[rdx].tokenarray
                        mov eax,[rcx].asm_tok.tokval
                        mov edx,[rcx+asm_tok].asm_tok.tokval
                        mov ecx,[rcx+asm_tok*3].asm_tok.tokval
                        .if ( eax == T_DOT_STATIC || eax == T_DOT_OPERATOR ||
                              eax == T_DOT_INLINE || edx == T_PROTO || ecx == T_PROTO )
                            .while GetTextLine( &[rdi+1] )
                                .continue .if ( B[rdi+1] == 0 )
                                inc rdi
                                mov rdi,tstrstart(rdi)
                                dec rdi
                                mov B[rdi],10
                               .break
                            .endw
                        .elseif GetTextLine(rdi)
                            mov rdi,tstrstart(rdi)
                        .endif
                        .if ( rax )
                            tstrlen(rdi)
                            add eax,tcount
                            .if ( eax >= MaxLineLength )
                                mov rdx,p
                                sub rsi,[rdx].input
                                sub rdi,[rdx].output
                                sub rbx,[rdx].tokenarray
                                mov rax,tdst
                                sub rax,[rdx].output
                                mov tdst,rax
                                .if ( InputExtend( rdx ) == FALSE )
                                    .return asmerr( 2039 )
                                .endif
                                mov rdx,p
                                add rbx,[rdx].tokenarray
                                add rsi,[rdx].input
                                mov rax,[rdx].output
                                add rdi,rax
                                add tdst,rax
                            .endif
                            tstrcpy( rsi, rdi )
                            mov rdx,p
                            mov rdi,tdst
                            mov ecx,tcount
                            jmp continue
                        .endif
                    .endif
                .endif
                mov rdx,p
                mov rsi,[rdx].input
                mov rdi,[rdx].output
                movsb
                mov ecx,1
                jmp default
            .endsw
            movsb
            inc ecx
        .endw
        .endc
      .default
       default:
        mov eax,MaxLineLength
        sub eax,32
        mov maxlen,eax
        dec eax
        mov maxl_1,eax
        mov [rbx].string_delim,0
        ;
        ; this is an undelimited string,
        ; so just copy it until we hit something that looks like the end.
        ; this format is used by the INCLUDE directive, but may also
        ; occur inside the string macros!
        ;
        ; v2.05: also stop if a ')' is found - see literal2.asm regression test
        ;
        .while ( ecx < maxlen )
            movzx eax,B[rsi]
            .break .if !eax
            .break .if islspace( eax )
            .break .if eax == ','
            .if ( eax == '(' )
                inc [rdx].brachets
            .elseif eax == ')'
                dec [rdx].brachets
               .break
            .endif
            .break .if ( eax == '%' )
            .break .if ( eax == ';' && [rdx].flags == TOK_DEFAULT )
            .if ( eax == BSLASH )
                .if ( [rdx].flags == TOK_DEFAULT || [rdx].flags & TOK_LINE )
                    mov tcount,ecx
                    ConcatLine( rsi, ecx, rdi, rdx )
                    mov ecx,tcount
                    mov rdx,p
                    .if ( eax != EMPTY )
                        or [rdx].flags3,TF3_ISCONCAT
                        .continue .if ecx
                        .return( EMPTY )
                    .endif
                .endif
            .elseif ( eax == '!' && B[rsi+1] && ecx < maxl_1 )
                ;
                ; v2.08: handle '!' operator
                ;
                movsb
                .if ( B[rsi] == '(' ) ; v2.41.13: added
                    inc [rdx].brachets
                .elseif ( B[rsi] == ')' )
                    dec [rdx].brachets
                .endif
            .endif
            movsb
            inc ecx
        .endw
    .endsw
    .if ( ecx == maxlen )
        asmerr( 2041 )
    .else
        xor eax,eax
        mov [rdi],al
        inc rdi
        mov [rbx].token,T_STRING
        mov [rbx].stringlen,ecx
        mov [rdx].input,rsi
        mov [rdx].output,rdi
    .endif
    ret
    endp


    assume rdx:nothing, rsi:ptr line_status

get_special_symbol proc __ccall uses rsi rdi rbx buf:token_t, p:ptr line_status

    ldr rbx,buf
    ldr rsi,p

    mov rdi,[rsi].input
    mov eax,[rdi]
    .switch al
    .case ':' ; T_COLON binary operator (0x3A)
        inc [rsi].input
        lea rcx,__dcolon
        .if ( ah == ':' )
            inc [rsi].input
            mov [rbx].token,T_DBL_COLON
            mov [rbx].string_ptr,rcx
        .else
            inc rcx
            mov [rbx].token,T_COLON
            mov [rbx].string_ptr,rcx
        .endif
        .endc
    .case '%' ; T_PERCENT (0x25)
        shr eax,8
        or  eax,0x202020
        .if ( eax == 'tuo' ) ; %OUT directive?
            mov rax,[rsi].input
            .if !islabel( [rax+4] )
                mov [rbx].token,T_DIRECTIVE
                mov [rbx].tokval,T_ECHO
                mov [rbx].dirtype,DRT_ECHO
                mov rdi,[rsi].output
                mov rcx,[rsi].input
                add [rsi].input,4
                add [rsi].output,5
                mov eax,[rcx]
                mov [rdi],eax
                xor eax,eax
                mov [rdi+4],al
               .endc
            .endif
        .endif
        inc [rsi].input
        .if ( [rsi].flags == TOK_DEFAULT && [rsi].index == 0 )
            or [rsi].flags3,TF3_EXPANSION
            .return EMPTY
        .endif
        lea rax,__percent
        mov [rbx].token,T_PERCENT
        mov [rbx].string_ptr,rax
       .endc
    .case '('
        ;
        ; 0x28: T_OP_BRACKET operator - needs a matching ')'
        ; v2.11: reset c-expression flag if a macro function call is detected
        ; v2.20: set cstring to allow escape chars (\") in @CStr( string )
        ; v2.20: removed auto off switch for asmc_syntax in macros
        ; v2.20: added more test code for label() calls
        ; v2.30: added invocation for reg(...) if typedef
        ; v2.32: .pragma comment(linker,"
        inc [rsi].brachets
        xor ecx,ecx
        .if ( [rsi].index == 2 && [rbx-2*asm_tok].tokval == T_DOT_PRAGMA )
            inc [rsi].cstring
        .elseif ( ah == ')' && [rbx-asm_tok].token == T_REG )
            ;
            ; REG() expans as CALL REG
            ;
            mov [rbx-asm_tok].IsProc,1
        .elseif ( [rsi].index && [rbx-asm_tok].token == T_REG )
            mov ecx,[rbx-asm_tok].tokval
            .if ( GetValueSp( ecx ) & OP_RGT8 )
                .if ( GetStdAssume( GetRegNo( ecx ) ) )
                    mov [rbx-asm_tok].IsProc,1
                .endif
            .endif
            mov eax,[rdi]
            xor ecx,ecx
        .elseif ( [rsi].index && ( [rbx-asm_tok].token == T_ID || [rbx-asm_tok].token == T_REG ) )
            xor eax,eax
            lea rdi,[rbx-asm_tok]
            .if ( [rdi].asm_tok.token == T_ID )
                SymFindID( rdi )
            .endif
            .if ( rax && [rax].asym.state == SYM_TMACRO )
                SymFind( [rax].asym.string_ptr )
            .endif
            xor edx,edx
            xor ecx,ecx
            .if ( [rsi].index > 2 && [rbx-2*asm_tok].token == T_DOT )
                .if !( rax && [rax].asym.state == SYM_MACRO )
                    mov eax,1
                    mov edx,SYM_TYPE
                .endif
            .endif
            .if ( rax )
                .if !edx
                    movzx edx,[rax].asym.state
                .endif
                .switch
                .case ( Options.strict_masm_compat == 1 )
                    .endc .if ( edx != SYM_MACRO )
                    .endc .if ( !( [rax].asym.isfunc ) )
                     and [rsi].flags2,not DF_CEXPR
                    .endc
                .case ( edx == SYM_MACRO )
                    .if ( [rax].asym.isfunc )
                        and [rsi].flags2,not DF_CEXPR
                        .if ( [rax].asym.predefined && [rax].asym.hash == HASH(@CStr) )
                            inc [rsi].cstring
                           .endc
                        .endif
                        mov [rdi].asm_tok.IsFunc,1
                       .endc
                    .endif
                    .endc .if ( [rax].asym.predefined )
                    .endc .if ( ![rax].asym.string_ptr )
                    SymFind( [rax].asym.string_ptr )
                    xor ecx,ecx
                    .if ( rax && [rax].asym.isproc )
                        mov [rdi].asm_tok.IsProc,1
                        inc [rsi].cstring
                    .endif
                    .endc
                .case ( edx == SYM_TYPE ) ;  structure, union, typedef, record

                    ; [...].type.x(...)

                    mov eax,[rsi].index
                    .if ( eax == 1 || [rdi-asm_tok].asm_tok.token != T_DOT )

                        ; type(...)

                        .endc .if ( [rdi-asm_tok].asm_tok.token == T_ID )
                        .endc .if ( CurrSeg == NULL )
                         mov rdx,CurrSeg
                         mov rdx,[rdx].asym.seginfo
                        .endc .if ( [rdx].seg_info.segtype != SEGTYPE_CODE )
                    .else
                        .fors ( rdi-=asm_tok, edx = 0 : eax > 0 : eax--, rdi-=asm_tok )
                            mov cl,[rdi].asm_tok.token
                            mov ch,[rdi-asm_tok].asm_tok.token
                            .switch pascal cl
                            .case T_ID
                               .break .if ( ch != T_DOT && !edx )
                            .case T_CL_SQ_BRACKET
                                inc edx
                            .case T_OP_SQ_BRACKET
                                dec edx
                               .break .if ( ch != T_DOT && ch != T_ID && !edx )
                            .endsw
                        .endf
                    .endif
                .case ( edx == SYM_STACK )
                .case ( edx == SYM_INTERNAL )
                .case ( edx == SYM_EXTERNAL )
                .case ( [rax].asym.isproc )
                    mov [rdi].asm_tok.IsProc,1
                    inc [rsi].cstring
                   .endc
                .case ( edx == SYM_UNDEFINED )
                    mov rdx,[rsi].input
                    .if ( byte ptr [rdx+1] == ')' )
                        mov [rdi].asm_tok.IsProc,1
                    .endif
                    .endc
                .endsw
                mov ecx,[rdi].asm_tok.IsProc
            .else
                mov rdi,[rsi].input
                .if ( byte ptr [rdi+1] == ')' )
                    ;
                    ; undefined code label..
                    ;
                    ; label() or .if label()
                    ; ...
                    ; label:
                    ;
                    mov [rbx-asm_tok].IsProc,1
                .endif
            .endif
            mov rdi,[rsi].input
            mov eax,[rdi]
        .endif
        .if ( ( ecx || [rbx-asm_tok].IsProc ) && !Options.strict_masm_compat )
            mov rcx,[rsi].tokenarray
            mov [rcx].asm_tok.Expand,1
            ; [reg][...].proc()
            .if ( ( [rcx].asm_tok.token == T_OP_SQ_BRACKET || [rcx+asm_tok].asm_tok.token == T_OP_SQ_BRACKET ) &&
                    [rbx-asm_tok].IsProc )
                .for ( rdx = rbx : [rdx-asm_tok*2].asm_tok.token == T_DOT : rdx -= asm_tok*2 )
                .endf
                .if ( [rdx].asm_tok.token == T_DOT && [rdx-asm_tok].asm_tok.token == T_CL_SQ_BRACKET )
                    .for ( rdx -= asm_tok*2 : rdx > rcx : rdx -= asm_tok )
                        .break .if ( [rdx].asm_tok.token == T_OP_SQ_BRACKET )
                    .endf
                    .if ( [rdx].asm_tok.token == T_OP_SQ_BRACKET )
                        mov [rdx].asm_tok.IsProc,1
                    .endif
                .endif
            .endif
        .endif
        ;
        ; no break
        ;
    .case ')'
        .if ( al == ')' && [rsi].brachets )
            dec [rsi].brachets
            dec [rsi].cstring
        .endif
    .case '*'..'/'
        ;
        ; ')' : 0x29: T_CL_BRACKET
        ; '*' : 0x2A: binary operator
        ; '+' : 0x2B: unary|binary operator
        ; ',' : 0x2C: T_COMMA
        ; '-' : 0x2D: unary|binary operator
        ; '.' : 0x2E: T_DOT binary operator
        ; '/' : 0x2F: binary operator
        ;
        ; all of these are themselves a token
        ;
        inc [rsi].input
        mov [rbx].token,al
        mov [rbx].specval,0 ; initialize, in case the token needs extra data
        movzx eax,al        ; v2.06: use constants for the token string
        sub al,'('
        lea rcx,stokstr1
        lea rax,[rcx+rax*2]
        mov [rbx].string_ptr,rax
       .endc
    .case '[' ; T_OP_SQ_BRACKET operator - needs a matching ']' (0x5B)
    .case ']' ; T_CL_SQ_BRACKET (0x5D)
        inc [rsi].input
        mov [rbx].token,al
        movzx eax,al
        sub al,'['
        lea rcx,stokstr2
        lea rax,[rcx+rax*2]
        mov [rbx].string_ptr,rax
       .endc
    .case '=' ; (0x3D)
        .if ( ah != '=' )
            mov [rbx].token,T_DIRECTIVE
            mov [rbx].tokval,T_EQU
            mov [rbx].dirtype,DRT_EQUALSGN ;  to make it differ from EQU directive
            lea rax,__equ
            mov [rbx].string_ptr,rax
            inc [rsi].input
           .endc
        .endif
        ;
        ; fall through
        ;
    .default
        ;
        ; detect C style operators.
        ; DF_CEXPR is set if .IF, .WHILE, .ELSEIF or .UNTIL
        ; has been detected in the current line.
        ; will catch: '!', '<', '>', '&', '==', '!=', '<=', '>=', '&&', '||'
        ; A single '|' will also be caught, although it isn't a valid
        ; operator - it will cause a 'operator expected' error msg later.
        ; the tokens are stored as one- or two-byte sized "strings".
        ;
        tstrchr("=!<>&|", eax)
        mov edx,[rdi]
        .if ( rax && [rsi].flags2 & DF_CEXPR )
            mov al,[rax]
            mov rcx,[rsi].output
            inc [rsi].output
            mov [rcx],al
            inc [rsi].input
            mov [rbx].stringlen,1
            mov rdx,[rsi].input
            .if ( al == '&' || al == '|' )
                .if ( [rdx] == al )
                    inc rcx
                    mov [rcx],al
                    inc [rsi].output
                    inc [rsi].input
                    mov [rbx].stringlen,2
                    ;
                    ; v2.24 proc( &arg )
                    ;
                .elseif ( al == '&' && ( [rbx-asm_tok].token == T_COMMA || [rbx-asm_tok].token == T_OP_BRACKET ) )
                    mov [rbx].token,al
                    lea rax,__amp
                    mov [rbx].string_ptr,rax
                   .endc
                .endif
            .elseif ( B[rdx] == '=' )
                inc rcx
                mov B[rcx],'='
                inc [rsi].output
                inc [rsi].input
                mov [rbx].stringlen,2
            .endif
            xor eax,eax
            mov [rbx].token,T_STRING
            mov [rbx].string_delim,al
            mov [rcx+1],al
            inc [rsi].output
           .endc
        .endif
        .if ( dl == '&' ) ; v2.08: ampersand is a special token
            inc [rsi].input
            mov [rbx].token,dl
            lea rax,__amp
            mov [rbx].string_ptr,rax
           .endc
        .endif
        ;
        ; anything we don't recognise we will consider a string,
        ; delimited by space characters, commas, newlines or nulls
        ;
        .return get_string(rbx, rsi)
    .endsw
    .return( 0 )
    endp


get_number proc __ccall uses rsi rdi rbx buf:token_t, p:ptr line_status

    ldr rbx,buf
    ldr rsi,p
    mov rdx,[rsi].input
    xor edi,edi
ifdef CHEXPREFIX
   .new prefix:byte = 0
    mov eax,[rdx]
    or  eax,0x2000
    .if ( ax == 'x0' )
        add rdx,2
        inc prefix
    .endif
endif
    ;
    ; Read numbers 0..9 and a..f
    ;
    .while 1
        .if ( isldigit( [rdx] ) )
            sub eax,'0'
            mov ecx,eax
            mov eax,1
            shl eax,cl
            or  edi,eax
        .elseif ( islxdigit( eax ) )
            or  eax,0x20
            add eax,10 - 'a'
            mov ecx,eax
            mov eax,1
            shl eax,cl
            or  edi,eax
        .else
            or  eax,0x20
           .break
        .endif
        inc rdx
    .endw
    mov rcx,rdx
ifdef CHEXPREFIX
    .if ( prefix && al != '.' )
        mov eax,16
        .if !edi
            xor eax,eax
        .endif
    .else
endif
    .switch eax
    .case '.'
        ;
        ; valid floats look like: (int)[.(int)][r(int)]
        ; Masm also allows hex format, terminated by 'r' (3F800000r)
        ;
        xor edi,edi
        mov eax,1
        .while al
            mov al,[rdx]
            .if ( eax == '.' )
                add ah,1
            .elseif ( al < '0' || al > '9' )
                or al,0x20
                .if !( prefix && al >= 'a' && al <= 'f' )
                    .if ( ( al != 'e' && al != 'p' ) || edi )
                        .break
                    .endif
                    inc edi
                    ;
                    ; accept e+2 / e-4 / p-3 /etc.
                    ;
                    mov al,[rdx+1]
                    .if ( al == '+' || al == '-' )
                        inc rdx
                    .endif
                .endif
            .endif
            inc rdx
        .endw
        .if ( !prefix || ( al != 'f' && al != 'l' ) )
            xor eax,eax
            dec rdx
        .endif
    .case 'r'
        mov [rbx].token,T_FLOAT
        mov [rbx].floattype,al
        inc rdx
        jmp number_done
    .case 'h'
        mov eax,16
        inc rdx
       .endc
    .case 'y'
        xor eax,eax
        .if ( edi & 3 )
            mov eax,2
            inc rdx
        .endif
       .endc
    .case 't'
        xor eax,eax
        .if ( edi & 0x03FF )
            mov eax,10
            inc rdx
        .endif
        .endc
    .case 'q'
        .if ( !( edi & 0x00FF ) )
            mov [rbx].token,T_FLOAT
            mov [rbx].floattype,'q'
            inc rdx
            jmp number_done
        .endif
    .case 'o'
        xor eax,eax
        .if ( edi & 0x00FF )
            mov eax,8
            inc rdx
        .endif
        .endc
    .default
        mov cl,MODULE.radix
        mov eax,1
        shl eax,cl
        dec rdx
        mov cl,[rdx]
        or  cl,20h
        .if ( ( cl == 'b' || cl == 'd' ) && edi >= eax )
            mov rax,[rsi].input
            mov ch,'1'
            .if ( cl != 'b' )
                mov ch,'9'
            .endif
            .while ( rax < rdx && B[rax] <= ch )
                inc rax
            .endw
            .if ( rax == rdx )
                mov eax,2
                .if ( cl != 'b' )
                    mov eax,10
                .endif
                mov rcx,rdx
                inc rdx
               .endc
            .endif
        .endif
        inc rdx
        mov cl,MODULE.radix
        mov eax,1
        shl eax,cl
        cmp edi,eax
        mov eax,0
        mov rcx,rdx
        .ifc
            movzx eax,MODULE.radix
        .endif
    .endsw
ifdef CHEXPREFIX
    .endif
endif
    .if ( eax )
        mov [rbx].token,T_NUM
        mov [rbx].numbase,al
        sub rcx,[rsi].input
        mov [rbx].itemlen,ecx
    .else
        mov [rbx].token,T_BAD_NUM
        .while ( islabel( [rdx] ) )
            inc rdx
        .endw
    .endif
number_done:
    mov rcx,rdx
    mov rdx,rsi
    mov rdi,[rdx].line_status.output
    mov rsi,[rdx].line_status.input
    sub rcx,rsi
    rep movsb
    xor eax,eax
    mov [rdi],al
    inc rdi
    mov [rdx].line_status.input,rsi
    mov [rdx].line_status.output,rdi
    ret
    endp


    assume rdx:ptr line_status

get_id proc __ccall uses rsi rdi rbx buf:token_t, p:ptr line_status

   .new IsResWord:byte = 1

    ldr rbx,buf
    ldr rdx,p

    mov rsi,[rdx].input
    mov rdi,[rdx].output
    movzx eax,word ptr [rsi]
    .switch
    .case eax == '"L'
       .endc .if ( ![rdx].brachets )
        stosb
        inc [rdx].input
        inc [rdx].output
       .return get_string( rbx, rdx )
    .case al == '@'         ; v3.37: skip local labels in option class:reg
        mov [rbx].AtLabel,1
    .case al == '_'
        mov IsResWord,0
    .endsw
    stosb
    inc rsi
ifdef _WIN64
    mov r10,rbx
endif
    movzx ecx,al
    movzx ebx,al
    or  cl,0x20
    xor ecx,( FNVPRIME * FNVBASE ) and 0xFFFFFFFF
    xor ebx,( FNVPRIME * FNVBASE ) and 0xFFFFFFFF

if DOTNAMEX
continue_scan:
endif
    .while islabel( [rsi] )
        stosb
        inc  rsi
        imul ebx,ebx,FNVPRIME
        imul ecx,ecx,FNVPRIME
        xor  bl,al
        or   al,0x20
        xor  cl,al
    .endw
if DOTNAMEX
    ;
    ; if the name starts with a dot then accept dots
    ; within the name (though not as last char). OPTION DOTNAME
    ; must be on.
    ;
    .if ( al == '.' && MODULE.dotname )

        mov IsResWord,0
        mov rax,[rdx].output
        .if ( B[rax] == '.' )
            ;
            ; allow .name..
            ; allow .name.00100
            ;
            .if ( islabel([rsi+1]) || eax  == '.' )
                mov al,'.'
                stosb
                inc  rsi
                jmp continue_scan
            .endif
        .endif
    .endif
endif
    mov eax,ebx
ifdef _WIN64
    mov rbx,r10
else
    mov ebx,buf
endif
    mov [rbx].hash1,ecx
    mov [rbx].hash2,eax
    mov rcx,rdi
    sub rcx,[rdx].output
    mov [rbx].idlen,cl

    .if ( ecx > max_resw_len )
        mov IsResWord,0
        .if ( ecx > MAX_ID_LEN )
            mov rdi,rdx
            asmerr( 2043 )
            mov rdx,rdi
            mov rdi,[rdx].output
            add rdi,MAX_ID_LEN
            mov ecx,MAX_ID_LEN
        .endif
    .endif
    xor eax,eax
    stosb
    .if ( ecx == 1 )
        mov IsResWord,al
        mov rax,[rdx].output
        .if ( B[rax] == '?' )
            inc [rdx].input
            mov [rbx].token,T_QUESTION_MARK
            mov [rbx].string_ptr,&__quest
           .return
        .endif
        xor eax,eax
    .endif

    .if ( IsResWord )

        mov eax,[rbx].hash1
        mov ecx,[rbx].hash1
        and eax,HASH_TABITEMS-1
ifdef _WIN64
        .for ( r10 = &resw_table, r8 = &ResWordTable,
               ax = [r10+rax*2] : eax : ax = [r8+rax*8].ReservedWord.next )
            .break .if ( ecx == [r8+rax*8].ReservedWord.hash )
else
        .for ( ax = resw_table[eax*2] : eax : ax = ResWordTable[eax*8].next )
            .break .if ( ecx == ResWordTable[eax*8].hash )
endif
        .endf
    .endif
    mov rcx,[rdx].output
    mov [rdx].output,rdi
    mov rdi,[rdx].input
    mov [rdx].input,rsi
    mov [rbx].tokval,eax
    .switch
    .case ( eax == 0 )
        .if ( B[rcx] == '.' && !MODULE.dotname )
            inc rdi
            mov [rdx].output,rcx
            mov [rdx].input,rdi
            mov ecx,T_DOT
            lea rax,stokstr1[('.' - '(') * 2]
            mov [rbx].string_ptr,rax
           .endc
        .endif
        mov ecx,T_ID
       .endc
    .case ( eax == T_DOT_NEW )
        inc [rdx].cstring
        jmp special
    .case ( eax == T_DOT_ELSEIF )
    .case ( eax == T_DOT_WHILE )
    .case ( eax == T_DOT_CASE )
        mov [rbx].HllCode,1
        jmp special
    .case ( eax == T_SYSCALL ) ; v2.24 hack for syscall..
        .if ( [rdx].index )
            jmp special
        .endif
        mov eax,T_SYSCALL_
        mov [rbx].tokval,eax
    .case ( eax >= SPECIAL_LAST )


        ; if -Zm is set, the following from the Masm docs is relevant:
        ;
        ; Reserved Keywords Dependent on CPU Mode with OPTION M510
        ;
        ; With OPTION M510, keywords and instructions not available in the
        ; current CPU mode (such as ENTER under .8086) are not treated as
        ; keywords. This also means the USE32, FLAT, FAR32, and NEAR32 segment
        ; types and the 80386/486 registers are not keywords with a processor
        ; selection less than .386.
        ; If you remove OPTION M510, any reserved word used as an identifier
        ; generates a syntax error. You can either rename the identifiers or
        ; use OPTION NOKEYWORD. For more information on OPTION NOKEYWORD, see
        ; OPTION NOKEYWORD, later in this appendix.
        ;
        ; The current implementation of this rule below is likely to be improved.

        .if ( MODULE.m510 )

            ; checking the cpu won't give the expected results currently since
            ; some instructions in the table (i.e. MOV) start with a 386 variant!

            GetInstrTable(eax)
            movzx ecx,[rax].Instruction.cpu
            mov edx,GetCpu(ecx)
            mov ecx,GetCpuExtensions(ecx)
            mov edi,GetCurrCpu()
            mov esi,GetCpuExtensions(CurrCpu)
            .if ( edx > edi || ecx > esi )
                mov ecx,T_ID
                mov [rbx].tokval,0
               .endc
            .endif
        .endif
        mov ecx,T_INSTRUCTION
       .endc
    .default
     special:
        mov rcx,GetSpecialTable(eax)
        mov [rbx].bytval,[rcx].special_item.bytval
        movzx eax,[rcx].special_item.type
        .switch eax
        .case RWT_REG
            mov ecx,T_REG
           .endc
        .case RWT_DIRECTIVE
            .if ( [rdx].flags2 == 0 )
                mov [rdx].flags2,[rcx].special_item.value
            .endif
            mov ecx,T_DIRECTIVE
           .endc
        .case RWT_UNARY_OP
            mov ecx,T_UNARY_OPERATOR
           .endc
        .case RWT_BINARY_OP
            mov ecx,T_BINARY_OPERATOR
           .endc
        .case RWT_STYPE
            mov ecx,T_STYPE
           .endc
        .case RWT_RES_ID
            mov ecx,T_RES_ID
           .endc
        .default
            mov ecx,T_ID
            mov [rbx].tokval,0
        .endsw
    .endsw
     mov [rbx].token,cl
    .return( 0 )
    endp


get_id_in_backquotes proc fastcall uses rsi rdi rbx buf:token_t, p:ptr line_status

    mov rsi,[rdx].input
    mov rdi,[rdx].output
    inc rsi
ifdef _WIN64
    mov r10,rcx
else
    push ecx
endif
    mov ecx,FNVBASE
    mov ebx,FNVBASE

    .while 1 ; v2.37.51
        lodsb
        .break .if ( al == '`' )
        .if ( !al || al == ';' )
            mov B[rdi],0
           .return asmerr( 2046 )
        .endif
        stosb
        imul ebx,ebx,FNVPRIME
        imul ecx,ecx,FNVPRIME
        xor  bl,al
        or   al,0x20
        xor  cl,al
    .endw
    mov eax,ebx
ifdef _WIN64
    mov rbx,r10
else
    pop ebx
endif
    mov [rbx].token,T_ID
    mov [rbx].hash1,ecx
    mov [rbx].hash2,eax
    mov rcx,rdi
    sub rcx,[rdx].output
    mov [rbx].idlen,cl
    mov [rdx].input,rsi
    xor eax,eax
    stosb
    mov [rdx].output,rdi
    ret
    endp


;
; save symbols in IFDEF's so they don't get expanded
;
StartComment proc fastcall p:string_t
    tstrstart(rcx)
    .if ecx
        mov MODULE.inside_comment,cl
        inc rax
        .if tstrchr(rax, ecx)
            mov MODULE.inside_comment,0
        .endif
    .else
        asmerr( 2110 )
    .endif
    ret
    endp


    assume proc:public, rsi:nothing

GetToken proc fastcall uses rsi rdi rbx tokenarray:token_t, p:ptr line_status

    ;
    ; get one token.
    ; possible return values: NOT_ERROR, ERROR, EMPTY.
    ;
    ; names beginning with '.' are difficult to detect,
    ; because the dot is a binary operator. The rules to
    ; accept a "dotted" name are:
    ; 1.- a valid ID char is to follow the dot
    ; 2.- if buffer index is > 0, then the previous item
    ;     must not be a reg, ), ] or an ID.
    ; [bx.abc]    -> . is an operator
    ; ([bx]).abc  -> . is an operator
    ; [bx].abc    -> . is an operator
    ; varname.abc -> . is an operator
    ;

    xor eax,eax
    mov [rcx],rax
ifndef _WIN64
    mov [ecx+4],eax
endif
    mov rax,[rdx].input
    .switch
    .case isldigit( [rax] )
        .return get_number( rcx, rdx )
    .case islabel0( eax )
        .return get_id( rcx, rdx )
    .case ( al == '`' )
        .endc .if Options.strict_masm_compat
        .return get_id_in_backquotes( rcx, rdx )
    .case ( al == '.' )
        mov rax,[rdx].input
        .endc .if !islabel( [rax+1] )
        xor eax,eax
        .if ( eax != [rdx].index )
            movzx eax,[rcx-asm_tok].asm_tok.token
        .endif
        .if ( [rdx].index == 0 || ( eax != T_REG && eax != T_CL_BRACKET &&
              eax != T_CL_SQ_BRACKET && eax != T_ID ) )
            .return get_id( rcx, rdx )
        .endif
        ;
        ; added v2.29 for .break(n) and .continue(n)
        ; added v2.30 for .return and .new
        ;
        .if ( eax == T_CL_BRACKET )
            mov rsi,rcx
            lea rbx,[rcx-2*asm_tok]
            mov eax,1
            mov ecx,[rdx].index
            .fors ( ecx -= 2 : ecx > 1 : ecx--, rbx -= asm_tok )
                .if ( [rbx].token == T_OP_BRACKET )
                    dec eax
                   .break .ifz
                .elseif ( [rbx].token == T_CL_BRACKET )
                    inc eax
                .endif
            .endf
            .if ( ecx > 1 )

                ; .return id(..)

                sub ecx,1
                sub rbx,asm_tok
                .if ( [rbx-asm_tok].token == T_DOT )
                    sub ecx,2
                    sub rbx,2*asm_tok

                    ; .return [..].id(..)

                    .if ( [rbx].token == T_CL_SQ_BRACKET )
                        .for ( rbx -= asm_tok, ecx-- : ecx : ecx--, rbx -= asm_tok )
                            .break .if ( [rbx].token == T_OP_SQ_BRACKET )
                        .endf
                    .endif
                .endif
            .endif
            mov eax,[rbx-asm_tok].tokval
            mov rcx,rsi
        .else
            xor eax,eax
            .if ( [rdx].index > 1 )
                mov eax,[rcx-2*asm_tok].asm_tok.tokval
            .endif
        .endif
        .if ( eax == T_DOT_BREAK || eax == T_DOT_GOTOSW ||
              eax == T_DOT_CONTINUE || eax == T_DOT_RETURN )
            .return get_id( rcx, rdx )
        .endif
    .endsw
    .return get_special_symbol( rcx, rdx )
    endp


;
; create tokens from a source line.
; line:  the line which is to be tokenized
; start: where to start in the token buffer. If start == 0,
;    then some variables are additionally initialized.
; flags: 1=if the line has been tokenized already.
;
; Extend the size dynamically for large arrays
;

Tokenize proc __ccall uses rsi rdi rbx line:string_t, start:uint_t, tokenarray:token_t, flags:uint_t

  local rc, p:line_status

    ldr rcx,line
    mov p.input,rcx
    mov p.start,rcx
    mov p.tokenarray,ldr(tokenarray)
    mov p.outbuf,StringBuffer
    mov p.flags,flags
    mov p.index,ldr(start)
    mov p.flags2,0
    mov p.flags3,0
    mov p.cstring,0
    mov p.brachets,0

    .repeat
        .if ( ldr(start) == 0 )
            mov p.output,StringBuffer
            .if ( MODULE.inside_comment )
                .if tstrchr( p.start, MODULE.inside_comment )
                    mov MODULE.inside_comment,0
                .endif
                .break
            .endif
        .else
            mov p.output,StringBufferEnd
        .endif
        .while 1
            mov rsi,p.input
            .while ( islspace( [rsi] ) )
                inc rsi
            .endw
            mov p.input,rsi
            .if ( al == ';' && flags == TOK_DEFAULT )
                .while ( rsi > p.start )
                    .break .if !islspace( [rsi-1] )
                    dec rsi
                .endw
                mov p.input,rsi
                mov CurrComment,tstrcpy( CommentBuffer, rsi )
                mov B[rsi],0
            .endif
            imul ebx,p.index,asm_tok
            add rbx,p.tokenarray
            mov [rbx].tokpos,rsi

            .if ( B[rsi] == 0 )
                .if ( p.index > 1 && ( [rbx-asm_tok].token == T_COMMA || p.brachets ) &&
                      ( Parse_Pass == PASS_1 || !UseSavedState ) && !start )

                    movzx eax,p.brachets
                    .if ( eax == 0 )
                        IsMultiLine( p.tokenarray )
                    .endif
                    .if ( eax )
                        mov edi,tstrlen( p.output )
                        add edi,size_t
                        and edi,-size_t
                        add rdi,p.output
                        .if ( GetTextLine( rdi ) )
                            mov rdi,ltokstart( rdi )
                            .if ( ecx )
                            if 1 ; v2.41.10: concat text lines
                                .if ( ecx == '"' && [rbx-asm_tok].token == T_STRING &&
                                    [rbx-asm_tok].string_delim == cl )
                                    dec p.index
                                    mov rcx,[rbx-asm_tok].tokpos
                                    mov p.input,rcx
                                    tstrcpy( rcx, [rbx-asm_tok].string_ptr )
                                    mov ecx,[rbx-asm_tok].stringlen
                                    inc rdi
                                    lea rcx,[rax+rcx+1]
                                    tstrcpy( rcx, rdi )
                                .else
                                    tstrcpy( p.input, rdi )
                                .endif
                            else
                                tstrcpy( p.input, rdi )
                            endif
                                tstrlen( p.start )
                                mov ecx,MaxLineLength
                                sub ecx,32
                                .if ( eax >= ecx )
                                    .if ( InputExtend( &p ) == 0 )
                                        asmerr( 2039 )
                                        mov p.index,start
                                       .break
                                    .endif
                                .endif
                                .continue
                            .endif
                        .endif
                    .endif
                .endif
                .break
            .endif
            mov [rbx].string_ptr,p.output
            mov rc,GetToken( rbx, &p )
            imul ebx,p.index,asm_tok
            add rbx,p.tokenarray
            .switch
            .case ( eax == EMPTY )
                .continue
            .case ( eax == ERROR )
                ;
                ; skip this line
                ;
                mov p.index,start
               .break
            .case ( [rbx].token == T_DBL_COLON )
                .if ( !Options.strict_masm_compat )
                    mov rax,p.tokenarray
                    mov [rax].asm_tok.Expand,1
                .endif
               .endc
            .endsw
            .if ( !( flags & TOK_RESCAN ) )
                mov rax,p.tokenarray
                mov cl,[rax+asm_tok].asm_tok.token
                mov eax,p.index
                .if ( !eax || ( eax == 2 && ( cl == T_COLON || cl == T_DBL_COLON ) ) )
                    mov ecx,[rbx].tokval
                    .if ( [rbx].token == T_DIRECTIVE &&
                         ( [rbx].bytval == DRT_CONDDIR || ecx == T_DOT_ASSERT ) )
                        .if ( ecx == T_COMMENT )
                            ;
                            ; p.index is 0 or 2
                            ;
                            StartComment( p.input )
                           .break
                        .endif
                        mov edx,1
                        .if ( ecx == T_DOT_ASSERT )
                            dec edx
                            .if ( !( MODULE.assert ) )
                                mov rax,p.input
                                mov cl,[rax]
                                .while ( cl == ' ' || cl == 9 )
                                    inc rax
                                    mov cl,[rax]
                                .endw
                                .if ( cl == ':' )
                                    inc rax
                                    mov cl,[rax]
                                    .while ( cl == ' ' || cl == 9 )
                                        inc rax
                                        mov cl,[rax]
                                    .endw
                                    mov eax,[rax]
                                    or  eax,0x20202020
                                    .if ( eax == 'sdne' )
                                        mov ecx,T_ENDIF
                                        inc edx
                                    .endif
                                .endif
                            .endif
                        .endif
                        .if ( edx )
                            CondPrepare(ecx)
                            .if ( CurrIfState != BLOCK_ACTIVE )
                                ;
                                ; p.index is 1 or 3
                                ;
                                inc p.index
                               .break
                            .endif
                        .else
                            .break .if ( CurrIfState != BLOCK_ACTIVE )
                            ;
                            ; further processing skipped. p.index is 0
                            ;
                        .endif
                    .elseif ( CurrIfState != BLOCK_ACTIVE )
                        ;
                        ; further processing skipped. p.index is 0
                        ;
                        .break
                    .endif
                .endif
            .endif
            inc p.index
            mov eax,MaxLineLength
            shr eax,2
            .ifs ( p.index >= eax ) ; MAX_TOKEN
                dec p.index
                .if ( InputExtend( &p ) == FALSE )
                    asmerr( 2141 )
                    mov p.index,start
                   .break(1)
                .endif
                inc p.index
            .endif
            mov rax,p.output
            sub rax,StringBuffer
            add rax,size_t
            and rax,-size_t
            add rax,StringBuffer
            mov p.output,rax
        .endw
        mov rax,p.output
        sub rax,StringBuffer
        add rax,size_t
        and rax,-size_t
        add rax,StringBuffer
        mov p.output,rax
        mov StringBufferEnd,rax
        .break .if ( !p.brachets )
        .break .if ( flags == TOK_RESCAN )
        .break .if ( CurrIfState != BLOCK_ACTIVE )
        asmerr( 2157 )
    .until 1
    mov rbx,p.tokenarray
    imul eax,p.index,asm_tok
    add rbx,rax
    mov [rbx].token,T_FINAL
    mov al,p.flags3
    mov [rbx].bytval,al
    mov [rbx].string_ptr,&__null
    mov eax,p.index
    ret
    endp

    end
