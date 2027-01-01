.section .data
.set block,2048
.set volume,26
.set blocks,8192
.set payload,volume+25
.set first,5
.set second,first+(efi+block-1)/block
.set third,second+(core+block-1)/block
.set fourth,third+(rule+block-1)/block

.macro sector n
    .org (\n)*block
.endm

.macro be16 n
    .byte ((\n)>>8)&255,(\n)&255
.endm

.macro be32 n
    be16 ((\n)>>16)
    be16 (\n)
.endm

.macro both16 n
    .short \n
    be16 (\n)
.endm

.macro both32 n
    .long \n
    be32 (\n)
.endm

.macro label text, width
.Lname\@:
    .ascii "\text"
    .fill (\width)-(.-.Lname\@),1,32
.endm

.macro record addr, size, kind, name
.Lrec\@:
    .byte .Lend\@-.Lrec\@,0
    both32 (\addr)
    both32 (\size)
    .byte 100,1,1,0,0,0,0,\kind,0,0
    both16 1
    .byte .Llast\@-.Lid\@
.Lid\@:
    .ascii "\name"
.Llast\@:
    .balign 2
.Lend\@:
.endm

.macro folder addr,parent
    sector \addr
    record \addr,block,2,"\000"
    record \parent,block,2,"\001"
.endm

.macro descriptor id
    .byte \id
    .ascii "CD001"
    .byte 1
.endm

sector 16
descriptor 1
.byte 0
label "ESVRI",32
label "ESVRI",32
.zero 8
both32 (volume+blocks)
.zero 32
both16 1
both16 1
both16 block
both32 48
.long 24,0
be32 25
.long 0
record 20,block,2,"\000"
.fill 512,1,32
.fill 111,1,32
.rept 4
    .fill 16,1,48
    .byte 0
.endr
.byte 1

sector 17
descriptor 0
.ascii "EL TORITO SPECIFICATION"
.zero 41
.long 19

sector 18
descriptor 255

sector 19
.short 0xef01
.zero 26
.short 0x66aa,0xaa55
.byte 0x88,0
.short 0,0,blocks*4
.long volume

folder 20,20
record 21,block,2,"EFI"
record 23,block,2,"ESVRI"

folder 21,20
record 22,block,2,"BOOT"

folder 22,21
record (payload+first-2),efi,0,"BOOTX64.EFI;1"

folder 23,20
record (payload+second-2),core,0,"CORE.ELF;1"
record (payload+third-2),rule,0,"RULE.CAT;1"
record (payload+fourth-2),loom,0,"LOOM.CAT;1"

.macro path count,loc,parent,name,big
    .byte \count,0
    .if \big
        be32 \loc
        be16 \parent
    .else
        .long \loc
        .short \parent
    .endif
    .ascii "\name"
    .balign 2
.endm

.irp big,0,1
    sector (24+\big)
    path 1,20,1,"\000",\big
    path 3,21,1,"EFI",\big
    path 5,23,1,"ESVRI",\big
    path 4,22,2,"BOOT",\big
.endr

sector volume
.byte 0xeb,0x3c,0x90
label "ESVRI",8
.short 512
.byte 4
.short 4
.byte 2
.short 512,blocks*4
.byte 0xf8
.short 32,32,64
.long 0,0
.byte 0x80,0,0x29
.ascii "ESVR"
label "ESVRI",11
label "FAT16",8
.org volume*block+510
.short 0xaa55

.macro chain start,length
    .set curr,\start
    .rept ((\length)+block-1)/block-1
        .set curr,curr+1
        .short curr
    .endr
    .short 0xffff
.endm

.irp n,1,9
    sector (volume+\n)
    .short 0xfff8,0xffff,0xffff,0xffff,0xffff
    chain first,efi
    chain second,core
    chain third,rule
    chain fourth,loom
.endr

.macro file name,flags,cluster,size
    label "\name",11
    .byte \flags
    .zero 12
    .short 0x2821,\cluster
    .long \size
.endm

sector (volume+17)
file "ESVRI",8,0,0
file "EFI",16,2,0
file "ESVRI",16,4,0

sector payload
file ".",16,2,0
file "..",16,0,0
file "BOOT",16,3,0

sector (payload+1)
file ".",16,3,0
file "..",16,2,0
file "BOOTX64 EFI",32,first,efi

sector (payload+2)
file ".",16,4,0
file "..",16,0,0
file "CORE    ELF",32,second,core
file "RULE    CAT",32,third,rule
file "LOOM    CAT",32,fourth,loom

sector (payload+first-2)
.incbin "BOOTX64.EFI"
sector (payload+second-2)
.incbin "CORE.ELF"
sector (payload+third-2)
.incbin "RULE.CAT"
sector (payload+fourth-2)
.incbin "LOOM.CAT"
sector (volume+blocks)
