.text
.global catena_load
catena_load:
    push rbp
    push rbx
    push rsi
    push rdi
    push r12
    push r13
    push r14
    push r15
    sub rsp,152
    cld
    mov rbx,r8
    mov rdi,r8
    mov r13,rcx
    mov r12,[rdx+96]
    xor eax,eax
    mov ecx,120
    rep stosq
    lea rdi,[rsp+32]
    mov ecx,15
    rep stosq
    mov qword ptr [rsp+128],9
    test r12,r12
    jz .Lleave

    mov rcx,r13
    lea rdx,[rip+.Lloaded]
    lea r8,[rsp+40]
    call [r12+152]
    test rax,rax
    jnz .Lleave
    mov rax,[rsp+40]
    mov rcx,[rax+24]
    lea rdx,[rip+.Lfs]
    lea r8,[rsp+40]
    call [r12+152]
    test rax,rax
    jnz .Lleave
    mov rcx,[rsp+40]
    lea rdx,[rsp+40]
    call [rcx+8]
    test rax,rax
    jnz .Lleave
    mov r13,[rsp+40]
    lea rcx,[rip+.Lcore]
    mov edx,8388608
    lea r8,[rsp+48]
    call .LgetFile
    test rax,rax
    jnz .LcloseRoot
    lea rcx,[rip+.Lrule]
    mov edx,65536
    lea r8,[rsp+64]
    call .LgetFile
    test rax,rax
    jnz .LcloseRoot
    lea rcx,[rip+.LloomFile]
    mov edx,65536
    lea r8,[rbx+944]
    call .LgetFile
    test rax,rax
    jnz .LcloseRoot
    cmp qword ptr [rbx+952],0
    je .LcloseRoot
    mov qword ptr [rsp+128],0
.LcloseRoot:
    mov rcx,r13
    call [r13+16]
    test rax,rax
    jnz .LioFail
    cmp qword ptr [rsp+128],0
    jne .Lrelease

    mov rcx,[rsp+48]
    mov rdx,[rsp+56]
    mov r8,[rsp+64]
    mov r9,[rsp+72]
    call loom
    mov [rsp+128],rax
    cmp rax,1
    jne .Lrelease

    mov qword ptr [rsp+128],10
    lea r15,[rip+.Lspace]
    mov eax,[rip+.LoutJump]
    call .Lfind
    jnc .Lrelease
    cmp dword ptr [rdx+32],-1
    jne .Lrelease
    mov rax,[rdx+40]
    mov rax,[rax]
    mov [rbx],rax
    lea r14,[rip+.Lcolumns]
    xor ebp,ebp
.LbindColumn:
    mov eax,[r14+rbp*4]
    call .Lfind
    jnc .Lrelease
    mov eax,[rdx+32]
    test eax,eax
    jz .Lrelease
    cmp eax,16
    ja .Lrelease
    test ebp,ebp
    jnz .LsameRows
    mov [rbx+8],rax
.LsameRows:
    cmp [rbx+8],rax
    jne .Lrelease
    mov rax,[rdx+40]
    mov [rsp+80+rbp*8],rax
    inc ebp
    cmp ebp,6
    jb .LbindColumn

    mov qword ptr [rsp+128],11
    mov qword ptr [rbx+16],-1
    mov qword ptr [rbx+32],-1
    lea r14,[rbx+48]
    xor ebp,ebp
.Lpreflight:
    xor ecx,ecx
.Ltranspose:
    mov rdx,[rsp+80+rcx*8]
    mov rax,[rdx+rbp*8]
    mov [r14+rcx*8+8],rax
    inc ecx
    cmp ecx,6
    jb .Ltranspose
    mov rdx,[rsp+56]
    sub rdx,[r14+16]
    jc .Lrelease
    cmp rdx,[r14+24]
    jb .Lrelease
    mov rax,[r14+32]
    cmp rax,[r14+24]
    jb .Lrelease
    test rax,rax
    jz .Lrelease
    mov rdx,[r14+40]
    test edx,4095
    jnz .Lrelease
    sub rdx,rax
    jc .Lrelease
    cmp rdx,4096
    jae .Lrelease
    mov rcx,[r14+8]
    test ecx,4095
    jnz .Lrelease
    mov rdx,rcx
    add rdx,[r14+40]
    jc .Lrelease
    shr qword ptr [r14+40],12
    add rax,rcx
    cmp rcx,[rbx+32]
    jae .LminSet
    mov [rbx+32],rcx
.LminSet:
    cmp rax,[rbx+40]
    jbe .LmaxSet
    mov [rbx+40],rax
.LmaxSet:
    cmp qword ptr [r14+48],7
    ja .Lrelease
    inc ebp
    add r14,56
    cmp rbp,[rbx+8]
    jb .Lpreflight

    mov qword ptr [rsp+128],12
    lea r14,[rbx+48]
.LallocateRow:
    xor ecx,ecx
    mov edx,2
    test byte ptr [r14+48],1
    jz .LpageType
    mov edx,1
.LpageType:
    mov r8,[r14+40]
    mov r9,r14
    call [r12+40]
    test rax,rax
    jnz .Lrollback
    inc qword ptr [rsp+136]
    mov rdi,[r14]
    test rdi,rdi
    jz .Lrollback
    test edi,4095
    jnz .Lrollback
    mov rdx,[r14+40]
    shl rdx,12
    add rdx,rdi
    jc .Lrollback
    cmp rdi,[rbx+16]
    jae .LphysLo
    mov [rbx+16],rdi
.LphysLo:
    cmp rdx,[rbx+24]
    jbe .LphysHi
    mov [rbx+24],rdx
.LphysHi:
    cld
    mov rsi,[rsp+48]
    add rsi,[r14+16]
    mov rcx,[r14+24]
    rep movsb
    mov rcx,rdx
    sub rcx,rdi
    xor eax,eax
    rep stosb
    mov rdi,[r14]
    mov rsi,[rsp+48]
    add rsi,[r14+16]
    mov rcx,[r14+24]
    test rcx,rcx
    jz .LcheckZeros
    repe cmpsb
    jne .LbadCopy
.LcheckZeros:
    mov rcx,rdx
    sub rcx,rdi
    jz .Lverified
    xor eax,eax
    repe scasb
    jne .LbadCopy
.Lverified:
    add r14,56
    mov rax,[rsp+136]
    cmp rax,[rbx+8]
    jb .LallocateRow

    lea r14,[rbx+48]
    mov rbp,[rbx+8]
.Lreceipt:
    mov eax,0x204d4152
    call .Ltag3
    xor r13d,r13d
.Lfield:
    mov rdi,[r14+r13*8]
    call .Lshow64
    inc r13d
    cmp r13d,7
    jb .Lfield
    mov al,10
    out 0xe9,al
    add r14,56
    dec rbp
    jnz .Lreceipt
    mov eax,0x504d554a
    out 0xe9,al
    shr eax,8
    call .Ltag3
    mov rdi,[rbx]
    call .Lshow64
    mov al,10
    out 0xe9,al
    mov qword ptr [rsp+128],1
    jmp .Lrelease
.LbadCopy:
    mov qword ptr [rsp+128],13
.Lrollback:
    cmp qword ptr [rsp+136],0
    je .Lrelease
    dec qword ptr [rsp+136]
    imul rax,[rsp+136],56
    mov rcx,[rbx+rax+48]
    mov rdx,[rbx+rax+88]
    call [r12+48]
    jmp .Lrollback
.LioFail:
    mov qword ptr [rsp+128],9
.Lrelease:
    cmp qword ptr [rsp+128],1
    je .LfreeRule
    mov rcx,[rbx+944]
    test rcx,rcx
    jz .LfreeRule
    call [r12+72]
    mov qword ptr [rbx+944],0
    mov qword ptr [rbx+952],0
.LfreeRule:
    mov rcx,[rsp+64]
    test rcx,rcx
    jz .LfreeInput
    call [r12+72]
.LfreeInput:
    mov rcx,[rsp+48]
    test rcx,rcx
    jz .Lleave
    call [r12+72]
.Lleave:
    mov rax,[rsp+128]
    add rsp,152
    pop r15
    pop r14
    pop r13
    pop r12
    pop rdi
    pop rsi
    pop rbx
    pop rbp
    ret

.Ltag3:
    out 0xe9,al
    shr eax,8
    out 0xe9,al
    shr eax,8
    out 0xe9,al
    ret
.Lshow64:
    mov al,32
    out 0xe9,al
    lea rsi,[rip+.Ldigits]
    mov ecx,16
.LshowDigit:
    rol rdi,4
    mov eax,edi
    and eax,15
    mov al,[rsi+rax]
    out 0xe9,al
    dec ecx
    jnz .LshowDigit
    ret

.LgetFile:
    sub rsp,72
    mov [rsp+48],r8
    inc rdx
    mov [rsp+56],rdx
    mov qword ptr [rsp+64],9
    mov r8,rcx
    mov rcx,r13
    lea rdx,[rsp+40]
    mov r9d,1
    mov qword ptr [rsp+32],0
    call [rcx+8]
    test rax,rax
    jnz .LgetReturn
    mov ecx,2
    mov rdx,[rsp+56]
    lea r8,[rsp+32]
    call [r12+64]
    test rax,rax
    jnz .LfileClose
    mov r8,[rsp+32]
    mov rdx,[rsp+48]
    mov [rdx],r8
    mov rax,[rsp+56]
    mov [rdx+8],rax
    add rdx,8
    mov rcx,[rsp+40]
    call [rcx+32]
    test rax,rax
    jnz .LfileClose
    mov rdx,[rsp+48]
    mov rax,[rdx+8]
    cmp rax,[rsp+56]
    jae .LfileClose
    mov qword ptr [rsp+64],0
.LfileClose:
    mov rcx,[rsp+40]
    call [rcx+16]
    test rax,rax
    jz .LgetReturn
    mov qword ptr [rsp+64],9
.LgetReturn:
    mov rax,[rsp+64]
    add rsp,72
    ret

.LoutJump: .ascii "jump"
.Lcolumns: .ascii "destfromtakeneedroomattr"
.p2align 3
.Lloaded:
    .long 0x5b1b31a1
    .word 0x9562,0x11d2
    .byte 0x8e,0x3f,0,0xa0,0xc9,0x69,0x72,0x3b
.Lfs:
    .long 0x964e5b22
    .word 0x6459,0x11d2
    .byte 0x8e,0x39,0,0xa0,0xc9,0x69,0x72,0x3b
.Lcore:
    .word 92,'E','S','V','R','I',92,'C','O','R','E','.','E','L','F',0
.Lrule:
    .word 92,'E','S','V','R','I',92,'R','U','L','E','.','C','A','T',0
.LloomFile:
    .word 92,'E','S','V','R','I',92,'L','O','O','M','.','C','A','T',0
