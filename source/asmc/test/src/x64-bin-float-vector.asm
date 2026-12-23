; v2.39.13 -- allow macro expansion in vector assignment

define F 0.159154943
define D <{ F, F }>
define S <{ F, F, F, F }>
define X xmm0
define Y xmm1

_mm_mul_ps macro a, b
    mulps a,b
    retm<a>
    endm

_mm_mul_pd macro a, b
    mulpd a,b
    retm<a>
    endm

T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
ifdef BIN
.const
 align 16
__xmm@3e22f9833e22f9833e22f9833e22f983 label xmmword
 dd 0x3E22F983, 0x3E22F983  ; 0000 _ 0.15915494 0.15915494
 dd 0x3E22F983, 0x3E22F983  ; 0008 _ 0.15915494 0.15915494
__xmm@3fc45f306d9743643fc45f306d974364 label xmmword
 dq 0x3FC45F306D974364      ; 0010 _ 0.159154943
 dq 0x3FC45F306D974364      ; 0018 _ 0.159154943
endif
.code
 T<_mm_mul_ps(X, _mm_mul_ps(Y, S))>, <0x0f, 0x59, 0x0d, 0x19, 0x00, 0x00, 0x00, 0x0f, 0x59, 0xc1>
 T<_mm_mul_pd(X, _mm_mul_pd(Y, D))>, <0x66, 0x0f, 0x59, 0x0d, 0x1e, 0x00, 0x00, 0x00, 0x66, 0x0f, 0x59, 0xc1>
end
