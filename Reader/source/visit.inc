visit:
 call permit
 inc byte ptr [r12+0xcc]
 cmp byte ptr [r12+0xcc],6
 ja exhausted
 inc byte ptr [r12+0xca]
 mov al,[r12+0xca]
 mov [rbp+5],al
 mov ax,[rbp]
 mov [r12+0xce],ax
 mov rdi,rbp
ancestor:
 lea rdx,[r12+head]
 cmp rdi,rdx
 je resolve
 sub rdi,128
 cmp ax,[rdi]
 je cycle
 jmp ancestor
resolve:
 test ax,ax
 jz missing
 xor r13d,r13d
 xor edx,edx
scan:
 cmp ax,[r12+refs+rdx]
 jne skip
 test r13d,r13d
 jnz ambiguous
 lea r13d,[rdx*4+live]
 mov cl,[r12+refs+rdx+2]
 mov bl,[r12+0xea]
 and bl,cl
 cmp bl,cl
 jne denied
skip:
 add edx,16
 cmp edx,128
 jb scan
 test r13d,r13d
 jz missing
 cmp ax,[r12+r13+1]
 jne missing
 cmp byte ptr [r12+r13],':'
 jne broken
 mov [rbp+8],r13d
 movzx ecx,byte ptr [r12+r13+3]
 sub ecx,'0'
 cmp cl,[rbp+2]
 jne arity
 mov [rbp+4],cl
 movzx edx,byte ptr [r12+r13+4]
 sub edx,'0'
 cmp edx,7
 ja broken
 add edx,ecx
 cmp edx,10
 ja broken
 mov [rbp+3],dl
step:
 movzx ebx,byte ptr [rbp+4]
 cmp bl,[rbp+3]
 jae return_slot
 cmp byte ptr [r12+0xcb],0
 je exhausted
 dec byte ptr [r12+0xcb]
 movzx eax,byte ptr [rbp+2]
 sub ebx,eax
 mov r13d,[rbp+8]
 lea r13d,[r13+8+rbx*8]
 mov al,[r12+r13]
 movzx edx,byte ptr [r12+r13+6]
 mov ah,dl
 call binding
 test r9d,r9d
 jz missing
 mov [rbp+40],r9d
 mov al,[r12+r9+3]
 mov [rbp+36],al
 mov ax,[r12+r13+1]
 mov [rbp+44],ax
 movzx ecx,byte ptr [r12+r9+4]
 sub ecx,'0'
 cmp ecx,3
 ja broken
 mov [rbp+37],cl
 xor ebx,ebx
arg:
 cmp bl,[rbp+37]
 je evaluate
 lea esi,[r13+rbx+3]
 movzx eax,byte ptr [r12+rsi]
 cmp al,'.'
 je arity
 cmp al,'a'
 jae constant
 sub eax,'0'
from_slot:
 cmp al,[rbp+4]
 jae broken
 movzx eax,byte ptr [rbp+16+rax]
 jmp remember
constant:
 cmp al,105
 jb fixed_constant
 sub eax,105
 cmp eax,1
 ja broken
 movzx edx,word ptr [r12+0x188]
 test edx,edx
 jz missing
 lea edx,[rdx+rax+2]
 mov [r12+0x1b0+rax*2],dx
 movzx eax,byte ptr [r12+rdx]
fixed_constant:
 sub eax,'a'
 cmp eax,8
 jae broken
 lea esi,[rax*8+values]
 mov al,'L'
 call row
 xor eax,eax
 mov ecx,1
digits:
 lea rdx,[r12+rsi]
 movzx edx,byte ptr [rdx+rcx]
 sub edx,'0'
 cmp edx,9
 ja broken
 imul eax,eax,10
 add eax,edx
 inc ecx
 cmp ecx,7
 jb digits
 cmp byte ptr [r12+rsi],'+'
 je parsed
 cmp byte ptr [r12+rsi],'-'
 jne broken
 neg rax
parsed:
 mov [rdi],rax
 mov byte ptr [rdi+8],1
 mov al,[r12+0xc9]
remember:
 mov [rbp+32+rbx],al
 inc ebx
 jmp arg

evaluate:
 cmp byte ptr [rbp+36],'C'
 jne operation
 mov ax,[rbp+44]
 mov [rbp+128],ax
 mov al,[rbp+37]
 mov [rbp+130],al
 mov al,[rbp+5]
 mov [rbp+134],al
 mov eax,[rbp+32]
 mov [rbp+144],eax
 add rbp,128
 push r13
 call visit
 pop r13
 sub rbp,128
 mov [rbp+35],al
 mov al,'R'
 call pause_at
 call permit
operation:
 mov al,[rbp+36]
 mov esi,r13d
 call row
 mov r14,rdi
 xor ebx,ebx
take:
 cmp bl,[rbp+37]
 jae execute
 movzx eax,byte ptr [rbp+32+rbx]
 mov ecx,ebx
 call link
 cmp dl,1
 jne wrong_type
 mov [rbp+48+rbx*8],rax
 inc ebx
 jmp take
execute:
 mov cl,[rbp+36]
 cmp cl,'C'
 je child_result
 mov rax,[rbp+48]
 mov rdx,[rbp+56]
 cmp cl,'G'
 je guard
 cmp ebx,2
 jne arity
 cmp cl,'S'
 je subtract
 cmp cl,'A'
 je mask
 cmp cl,'P'
 je pack
 jmp missing
subtract:
 sub rax,rdx
 jo overflow
 jmp number
guard:
 cmp ebx,3
 jne arity
 cmp rax,rdx
 jl outside
 cmp rax,[rbp+64]
 jg outside
 jmp number
mask:
 and rax,rdx
 jmp number
pack:
 cmp rax,255
 ja outside
 cmp rdx,255
 ja outside
 shl edx,8
 or eax,edx
 mov dl,2
 jmp save
child_result:
 movzx eax,byte ptr [rbp+35]
 mov ecx,3
 call link
 jmp save
number:
 mov dl,1
save:
 mov [r14],rax
 mov [r14+8],dl
 movzx ebx,byte ptr [rbp+4]
 mov al,[r12+0xc9]
 mov [rbp+16+rbx],al
 inc byte ptr [rbp+4]
 jmp step
return_slot:
 mov esi,[rbp+8]
named_return:
 add esi,6
 movzx eax,byte ptr [r12+rsi]
 cmp al,'.'
 je no_return
 sub eax,'0'
returned:
 cmp al,[rbp+4]
 jae broken
 movzx ebx,byte ptr [rbp+16+rax]
 mov al,'R'
 call row
 mov eax,ebx
 xor ecx,ecx
 call link
 mov [rdi],rax
 mov [rdi+8],dl
 mov esi,[rbp+8]
 mov al,[r12+rsi+5]
 cmp dl,1
 jne returned_pair
 cmp al,'N'
 jne wrong_type
 jmp valid_role
returned_pair:
 cmp al,'P'
 jne wrong_type
valid_role:
 dec byte ptr [r12+0xcc]
 mov al,[r12+0xc9]
 ret

# Byte 8 stays zero until the row has a result.
row:
 movzx edx,byte ptr [r12+0xc9]
 cmp edx,64
 jae exhausted
 shl edx,5
 lea rdi,[r12+rdx+trace]
 inc byte ptr [r12+0xc9]
 mov qword ptr [rdi],0
 mov qword ptr [rdi+8],0
 mov qword ptr [rdi+16],0
 mov qword ptr [rdi+24],0
 mov [rdi+9],al
 mov ax,[rbp]
 mov [rdi+10],ax
 mov [rdi+12],si
 mov al,[rbp+4]
 mov [rdi+14],al
 mov al,[r12+0xcc]
 mov [rdi+15],al
 mov ax,[rbp+5]
 mov [rdi+30],ax
 ret

# The supplier retains its newest use, the consumer the preceding use.
link:
 test eax,eax
 jz broken
 cmp al,[r12+0xc9]
 jae broken
 mov [rdi+16+rcx],al
 dec eax
 shl eax,5
 lea rsi,[r12+rax+trace]
 mov dx,[rsi+20]
 mov [rdi+22+rcx*2],dx
 movzx edx,byte ptr [r12+0xc9]
 lea edx,[rcx+rdx*4]
 mov [rsi+20],dx
 movzx edx,byte ptr [rsi+8]
 test dl,dl
 jz broken
 mov rax,[rsi]
 ret

.macro refuse name n
\name:
 mov al,\n
 jmp finish
.endm
refuse missing,2
refuse ambiguous,3
refuse cycle,4
refuse exhausted,5
refuse arity,6
refuse broken,7
refuse no_return,8
refuse overflow,9
refuse outside,10
refuse no_space,11
refuse changed,12
refuse denied,13
refuse stale,14
refuse wrong_type,15
refuse unavailable,16
refuse bad_edit,17
refuse mismatch,18

