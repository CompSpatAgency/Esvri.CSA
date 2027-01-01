# Only the input paths are needed here. Never read a key through firmware.
.section .rdata,"a"
.balign 8
.LkeyInput: .quad 0x11d269c7387477c1,0x3b7269c9a000398e
.LkeyDevicePath: .quad 0x11d26d3f09576e91,0x3b7269c9a000398e
.bss
.balign 8
.global key_path
key_path: .quad 0,0,0,0,0
key_copy: .zero 128

.text
.global observe_keyboard
observe_keyboard:
    push rbp
    push rsi
    push rdi
    push r13
    push r14
    push r15
    sub rsp,1160
    cld
    lea r15,[rip+key_path]
    mov qword ptr [r15],1
    xor eax,eax
    mov [r15+8],rax
    mov [r15+16],rax
    mov [r15+24],rax
    lea rdi,[rip+key_copy]
    mov ecx,16
    rep stosq
    mov rcx,[rip+active]
    mov [r15+32],rcx
    test rcx,rcx
    jz .LkeyDone
    mov qword ptr [r15],2
    test r12,r12
    jz .LkeyDone
    cmp dword ptr [r12+12],184
    jb .LkeyDone
    cmp qword ptr [r12+176],0
    je .LkeyDone
    cmp qword ptr [r12+152],0
    je .LkeyDone

    # Eight handles and eight private copies of at most 124 bytes each.
    lea rdi,[rsp+56]
    mov ecx,137
    rep stosq
    mov qword ptr [r15],3
    mov ecx,2
    lea rdx,[rip+.LkeyInput]
    xor r8d,r8d
    lea r9,[rsp+40]
    mov qword ptr [r9],64
    lea rax,[rsp+64]
    mov [rsp+32],rax
    call [r12+176]
    test rax,rax
    jnz .LkeyDone
    mov qword ptr [r15],4
    mov r13,[rsp+40]
    test r13,r13
    jz .LkeyDone
    cmp r13,64
    ja .LkeyDone
    test r13b,7
    jnz .LkeyDone
    shr r13,3
    xor r14d,r14d
    xor ebp,ebp
.LkeyNext:
    mov qword ptr [r15],5
    mov rcx,[rsp+64+r14*8]
    test rcx,rcx
    jz .LkeyDone
    xor eax,eax
.LkeyPrior:
    cmp rax,r14
    je .LkeyRequest
    cmp rcx,[rsp+64+rax*8]
    je .LkeyDone
    inc eax
    jmp .LkeyPrior
.LkeyRequest:
    mov qword ptr [r15],6
    lea rdx,[rip+.LkeyDevicePath]
    lea r8,[rsp+48]
    mov qword ptr [r8],0
    call [r12+152]
    test rax,rax
    jz .LkeyRoute
    # The console splitter can have no device path.
    mov rdx,0x8000000000000003
    cmp rax,rdx
    jne .LkeyDone
    mov rdx,[rip+system_table_saved]
    test rdx,rdx
    jz .LkeyDone
    cmp dword ptr [rdx+12],48
    jb .LkeyDone
    mov rax,[rdx+40]
    cmp rax,[rsp+64+r14*8]
    jne .LkeyDone
    jmp .LkeyAdvance
.LkeyRoute:
    mov rsi,[rsp+48]
    cmp rsi,4096
    jb .LkeyDone
    lea rax,[rsi+123]
    cmp rax,rsi
    jb .LkeyDone
    shr rax,47
    jnz .LkeyDone
    mov qword ptr [r15],7
    cmp dword ptr [rsi],0x000c0102
    jne .LkeyDone
    mov eax,[rsi+4]
    cmp eax,0x0a0341d0
    je .LkeyRoot
    cmp eax,0x0a0841d0
    jne .LkeyDone
.LkeyRoot:
    lea rdx,[rsi+12]
    xor r9d,r9d
.LkeyBridge:
    cmp dword ptr [rdx],0x00060101
    jne .LkeyTerminal
    cmp r9d,16
    jae .LkeyDone
    cmp byte ptr [rdx+4],7
    ja .LkeyDone
    cmp byte ptr [rdx+5],31
    ja .LkeyDone
    inc r9d
    add rdx,6
    jmp .LkeyBridge
.LkeyTerminal:
    test r9d,r9d
    jz .LkeyDone
    cmp dword ptr [rdx],0x000c0102
    jne .LkeyDone
    mov eax,[rdx+4]
    cmp eax,0x030341d0
    je .LkeyHid
    cmp eax,0x030141d0
    jne .LkeyDone
.LkeyHid:
    cmp dword ptr [rdx+8],0
    jne .LkeyDone
    cmp dword ptr [rdx+12],0x0004ff7f
    jne .LkeyDone
    lea rcx,[rdx+16]
    sub rcx,rsi
    mov r8,rbp
    shl r8,7
    lea r8,[rsp+128+r8]
    mov rdi,r8
    rep movsb
    # Two handles for identical bytes still leave the supplier ambiguous.
    lea rdx,[rsp+128]
.LkeyDistinct:
    cmp rdx,r8
    je .LkeyAdd
    mov rsi,rdx
    mov rdi,r8
    mov ecx,16
    repe cmpsq
    je .LkeyAlias
    add rdx,128
    jmp .LkeyDistinct
.LkeyAlias:
    mov qword ptr [rsp+56],1
    mov rdi,r8
    mov ecx,16
    xor eax,eax
    rep stosq
    jmp .LkeyAdvance
.LkeyAdd:
    inc ebp
    mov [rsp+1152],eax
    mov [rsp+1156],r9d
.LkeyAdvance:
    inc r14d
    cmp r14,r13
    jb .LkeyNext
    mov qword ptr [r15],1
    mov rax,[rip+active]
    cmp [r15+32],rax
    jne .LkeyDone
    mov qword ptr [r15],8
    test ebp,ebp
    jz .LkeyDone
    mov [r15+8],rbp
    mov qword ptr [r15],9
    cmp ebp,1
    jne .LkeyDone
    cmp qword ptr [rsp+56],0
    jne .LkeyDone
    mov eax,[rsp+1152]
    mov [r15+16],rax
    mov eax,[rsp+1156]
    mov [r15+24],rax
    mov qword ptr [r15],0
    lea rsi,[rsp+128]
    lea rdi,[rip+key_copy]
    mov ecx,16
    rep movsq
.LkeyDone:
    cld
    mov rdi,rsp
    mov ecx,145
    xor eax,eax
    rep stosq
    add rsp,1160
    pop r15
    pop r14
    pop r13
    pop rdi
    pop rsi
    pop rbp
    ret
