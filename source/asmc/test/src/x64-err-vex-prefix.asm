
; v2.41.14: Evex-only instructions

.code

    ; error

    {vex}vcvtpd2dq  ymm0,[rax]
    {vex}vcvttpd2dq ymm0,[rax]
    {vex}vcvtpd2ps  ymm0,[rax]
    {vex}vmovd      xmm0,xmm1

    option avxencoding:prefer_VEX

    ; no error

    vcvtpd2dq  ymm0,[rax]
    vcvttpd2dq ymm0,[rax]
    vcvtpd2ps  ymm0,[rax]
    vmovd      xmm0,xmm1

    option avxencoding:no_EVEX

    ; error

    vcvtpd2dq  ymm0,[rax]
    vcvttpd2dq ymm0,[rax]
    vcvtpd2ps  ymm0,[rax]
    vmovd      xmm0,xmm1

    end

