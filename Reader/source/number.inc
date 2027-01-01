next_request:
 inc qword ptr [r12+0xc0]
 mov qword ptr [r12+0xc8],0
 mov qword ptr [r12+0xd0],0
 mov qword ptr [r12+0xe8],0
 mov byte ptr [r12+0xcb],32
 lea rdi,[r12+0x188]
 xor eax,eax
 mov ecx,15
 rep stosq
 mov rax,[r12+0xc0]
 cmp rax,[r12+0x20]
 jne stale
 movzx ebx,byte ptr [r12+0x28]
 test ebx,ebx
 jnz denied
 lea rbx,[r12+ports]
use_record:
 mov rdx,[rbx]
 mov [r12+0xd0],rdx
 mov al,dl
 call role
 cmp ecx,8
 je unavailable
 shl ecx,4
 mov eax,[r12+refs+rcx]
 test ax,ax
 jz unavailable
 mov [r12+0xe8],eax
enter:
 call permit
 movzx ecx,byte ptr [r12+0xd1]
 sub ecx,'0'
 cmp ecx,3
 ja arity
 lea rbp,[r12+head]
 mov ax,[r12+0xe8]
 mov [rbp],ax
 mov [rbp+2],cl
 mov word ptr [rbp+5],0
 mov byte ptr [rbp+4],0
input:
 movzx ebx,byte ptr [rbp+4]
 cmp bl,[rbp+2]
 je root_visit
 lea esi,[rbx*8+0x30]
supplied:
 mov al,'I'
 call row
 mov rax,[r12+rsi]
 mov [rdi],rax
 mov byte ptr [rdi+8],1
 mov al,[r12+0xc9]
 mov [rbp+16+rbx],al
 inc byte ptr [rbp+4]
 jmp input
root_visit:
 call visit
 mov [r12+0xd8],al
 mov rax,[r12+0xc0]
 mov [r12+0xe0],rax
 cmp byte ptr [rdi+8],1
 jne wrong_type
 cmp byte ptr [r12+0xd2],'N'
 jne wrong_type
 mov esi,0x100
 mov al,'O'
 call row
 call permit
 mov rax,[r12+0xe0]
 cmp rax,[r12+0xc0]
 jne stale
 movzx eax,byte ptr [r12+0xd8]
 xor ecx,ecx
 call link
 cmp dl,1
 jne wrong_type
 mov [rdi],rax
 mov [rdi+8],dl
put_number:
 mov [r12+0x100],rax
 mov rax,[r12+0xc0]
 mov [r12+0x108],rax
 mov al,1
finish:
 mov rsp,r15
 mov [r12+0xc8],al
 ret
pause_at:
 mov [r12+9],al
 ret

permit:
 push rbx
 push rcx
 push rsi
 push rdi
 movzx ebx,byte ptr [r12+0x28]
 mov cl,[r12+0x1a]
 and cl,[r12+0x18e]
 cmp cl,[r12+0x18e]
 jne denied
 bt dword ptr [r12+0x19],ebx
 jnc denied
 cmp ebx,3
 jne rights_ok
 test byte ptr [r12+0x19],2
 jz denied
rights_ok:
 movzx ebx,byte ptr [r12+0xea]
 mov al,[r12+0x18]
 and al,bl
 cmp al,bl
 jne denied
 cmp byte ptr [r12+0xd3],'D'
 je permitted
 cmp byte ptr [r12+0xd3],'P'
 jne denied
 cmp byte ptr [r12+0xeb],0
 jne mismatch
verify_live:
 test ebx,ebx
 jz permitted
 bsf eax,ebx
 btr ebx,eax
 shl eax,6
 lea rsi,[r12+live+rax]
 lea rdi,[r12+held+rax]
 mov ecx,64
 repe cmpsb
 jne changed
 jmp verify_live
permitted:
 pop rdi
 pop rsi
 pop rcx
 pop rbx
 ret
