.include "source/map.inc"
start:
 movabs r15,0x31524b4d52565345
 cld
 lea r12,[rip+mail]
 mov r15,rsp
 lea rsi,[rip+bindings]
 lea rdi,[r12+links]
 mov ecx,56
 rep movsb
 lea rsi,[rip+constants]
 lea rdi,[r12+values]
 mov ecx,64
 rep movsb
seed_supplied:
 mov rax,[rip+diff]
 mov [r12+live+64],rax
 mov rax,[rip+diff+8]
 mov [r12+live+72],rax
 mov byte ptr [r12+refs+18],2
 mov ax,[rip+diff+1]
 mov [r12+refs+16],ax
 lea rsi,[r12+live]
 lea rdi,[r12+held]
 mov ecx,16
 rep movsq
 lea rsi,[rip+book]
 lea rdi,[r12+sheet]
 mov ecx,book_end-book
 rep movsb
 call read_path
 mov al,[r12+logbook+4]
 mov [r12+links+2],al
 lea rsi,[rip+recipe]
 mov rax,[rsi]
 mov [r12+more],rax
 mov rax,[rsi+8]
 mov [r12+0x368],rax
 mov al,[rsi]
 call make
 cmp al,1
 jne fail
 cmp byte ptr [r12+mark+3],0
 jne unapproved
 mov rax,[rip+uses]
 mov [r12+ports],rax
 mov word ptr [r12+0x18],0x13e
 call weave
 lea rsi,[rip+spec]
 lea rdi,[rip+agreed]
 mov ecx,offset spec_size
 cmp ecx,offset review_size
 jne unapproved
 repe cmpsb
 jne unapproved
 # make has restored RSP. Neither copy needs the stack address.
 mov qword ptr [r12+temporary+32],0
 # The output has no file signature until all records have been installed.
 lea rsi,[rip+shell+2]
 lea rdi,[rip+product+2]
 mov ecx,offset shell_size-2
 rep movsb
 lea rdi,[rip+product+raw_data]
 mov rsi,r12
 mov ecx,mirror/8
 rep movsq
 mov rsi,r12
 mov ecx,mirror/8
 rep movsq
 # PE checksum over 16-bit words. Count MZ now and write it last.
 lea rsi,[rip+product]
 mov edi,[rsi+0x3c]
 lea rdi,[rsi+rdi+0x58]
 mov dword ptr [rdi],0
 mov eax,0x5a4d
 mov ecx,(shell_size/2)-1
checksum:
 add rsi,2
 add ax,[rsi]
 adc ax,0
 loop checksum
 add eax,offset shell_size
 mov [rdi],eax
 mov word ptr [rip+product],0x5a4d
 mov al,1
 jmp fail
finish:
 mov rsp,r15
 jmp fail
unapproved:
 mov al,18
fail:
 mov [r12+control+12],al
 mov al,'Q'
 out 0xe9,al
halt:
 pause
 jmp halt
.include "source/make.inc"
.macro refuse name n
\name:
 mov al,\n
 jmp fail
.endm
refuse missing,2
refuse ambiguous,3
refuse broken,7
refuse wrong_type,15
refuse unavailable,16
refuse stale,14
refuse arity,6
.include "source/read.inc"
.include "source/weave.inc"
roles:
.ascii "DSABCJMR"
diff:
.incbin "source/difference.esvri"
bindings:
.incbin "source/links.esvri",0,16
.zero 8
.incbin "source/links.esvri",16
constants:
.incbin "source/values.esvri"
uses:
.incbin "source/port.esvri"
required:
.incbin "source/accept.esvri"
endbook:
recipe:
.incbin "source/compose.esvri"
book:
.incbin "sheet.in"
book_end:
spec:
.incbin "graph.in"
spec_end:
.set spec_size,spec_end-spec
agreed:
.incbin "approved.in"
review_finish:
.set review_size,review_finish-agreed
shell:
.incbin "empty.efi"
shell_end:
.set shell_size,shell_end-shell
.data
mail:
.zero mirror
product:
.zero shell_size
