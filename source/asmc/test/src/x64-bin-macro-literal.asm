
; v2.41.12: literal character operator !

literal macro string
    string
    endm

.code
 literal <.if ( cl !< 0 )>
 .endif
 literal <.if !!( cl == 0 )>
 .endif
 literal <.if ! !( cl == 0 )>
 .endif
 literal <.if !!!( cl == 0 )>
 .endif
 end

