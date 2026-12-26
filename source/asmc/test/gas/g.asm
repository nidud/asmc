.text
.intel_syntax noprefix
vmovd xmm0,xmm1
.ifdef __ASMC__
 {swap}vmovd xmm0,xmm1
.else
 vmovd.s xmm0,xmm1
.endif
