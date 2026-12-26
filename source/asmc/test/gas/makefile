g.o:
	as -mmnemonic=intel -o g.o g.asm
ifdef YACC
	../../asmc64 -q -bin a.asm
else
	..\..\asmc64 -q -bin a.asm
endif
	objdump -w -M intel -d -m i386:x86-64 g.o
	objdump -w -M intel -b binary -D -m i386:x86-64 a.bin
	pause
	rm g.o a.bin

