.386
.MODEL flat

DATADIR struct
dwAdr   dd ?
dwSize  dd ?
DATADIR ends

T macro S, B
 ifdef BIN
  db B
 else
  S
 endif
 endm
.code
;--- all methods must work and result in eax reading index 2 instead of 0
;   mov eax,DATADIR[2*sizeof DATADIR]
 T<mov eax,[ebp].DATADIR[2*sizeof DATADIR].dwSize>, <0x8b, 0x45, 0x14>
 T<mov eax,[ebp].DATADIR[2*DATADIR].dwSize>,        <0x8b, 0x45, 0x14>
 T<mov eax,[ebp][2*sizeof DATADIR].DATADIR.dwSize>, <0x8b, 0x45, 0x14>
 T<mov eax,[ebp].DATADIR.dwSize[2*sizeof DATADIR]>, <0x8b, 0x45, 0x14>
 T<mov eax,[ebp+2*sizeof DATADIR].DATADIR.dwSize>,  <0x8b, 0x45, 0x14>
end
