.balign 4096
supervisor:
.bss
.balign 4096
.zero userTop
.zero 64*4096
.text
.set book,96
.set bookEnd,232
.set quiet,168
.set sections,256
.set mapArea,16384
.set graphArea,147456
.set tables,userTop
.set guard,tables+64*4096
.set stackEnd,380928
.global wake
# RCX is the load plan. RDX points at the map prefix. R8 names this display use.
    .quad receive-wake
wake:
    push rbx
    push rbp
    push rsi
    push rdi
    push r12
    push r13
    push r14
    push r15
    sub rsp,40
    cld
    mov r12,rcx
    mov r13,rdx
    mov rbp,r8
    mov r15,[rcx+104]
    lea r14,[r15+409600]
    mov [r14+112],rsp
    mov qword ptr [r14+2000],1
    cmp qword ptr [r12+8],2
    jne .Lbroken
    cmp qword ptr [r12+96],5
    jne .Lbroken
    cmp qword ptr [r12+152],6
    jne .Lbroken
    cmp qword ptr [r12+144],379
    jne .Lbroken
    mov rax,[r12+48]
    mov [r14+72],rax
    lea rdx,[rip+wake]
    sub rdx,rax
    cmp rdx,[r12+72]
    jae .Lbroken
    add rdx,[r12+56]
    cmp rdx,[r12]
    jne .Lbroken
    mov rax,[r12+88]
    mov [r14+80],rax
    mov qword ptr [r14+2000],2
    lea rdi,[r14+graphArea]
    mov [r14+book],rdi
    mov rcx,[r12+952]
    mov [r14+104],rcx
    cmp rcx,65536
    ja .Lbroken
    mov rsi,[r12+944]
    rep movsb
    mov [r14+bookEnd],rdi
    call .Lindex
    .irp sec,1,2,3,4,5,6,7,8,9,10,11,12,17,18,19,20,21,22,31
        cmp qword ptr [r14+sections+16*\sec+8],0
        je .Lbroken
    .endr
    mov qword ptr [r14+2000],3
    mov ax,cs
    test al,3
    jnz .Lbroken
    xor eax,eax
    cpuid
    cmp eax,1
    jb .Lbroken
    mov eax,1
    cpuid
    mov eax,edx
    and eax,0x7010a30
    cmp eax,0x7010a30
    jne .Lbroken
    mov qword ptr [r14+2000],4
    mov eax,0x80000000
    cpuid
    cmp eax,0x80000008
    jb .Lbroken
    mov eax,0x80000001
    cpuid
    bt edx,20
    jnc .Lbroken
    mov eax,0x80000008
    cpuid
    movzx ecx,al
    cmp ecx,32
    jb .Lbroken
    cmp ecx,52
    ja .Lbroken
    mov [r14+2008],rcx
    mov qword ptr [r14+2000],5
    mov rax,cr4
    test eax,1<<9
    jz .Lbroken
    test eax,(1<<12)|(1<<17)|(1<<23)
    jnz .Lbroken
    mov rax,cr0
    test eax,12
    jnz .Lbroken
    mov ecx,0xc0000080
    rdmsr
    bt eax,10
    jnc .Lbroken
    mov qword ptr [r14+2000],6
    mov ecx,0x1b
    rdmsr
    test edx,edx
    jnz .Lbroken
    and eax,0xfffffd00
    cmp eax,0xfee00900
    jne .Lbroken
    mov qword ptr [r14+2000],7
    mov ecx,0x277
    rdmsr
    cmp al,6
    jne .Lbroken
    shr eax,24
    jnz .Lbroken
    mov qword ptr [r14+2000],8
    lea rdi,[r14+mapArea]
    mov [r14],rdi
    mov rsi,r13
    mov rax,[rsi]
    mov [r14+24],rax
    mov rcx,[rsi+8]
    mov [r14+48],rcx
    mul rcx
    test rdx,rdx
    jnz .Lbroken
    cmp rax,131056
    ja .Lbroken
    mov [r14+8],rax
    lea rcx,[rax+16]
    rep movsb
    mov eax,1
    mov rcx,r14
    mov edx,256
    call evaluate
    jnc .Lbroken
    get next
    cmp rax,2
    jne .Lbroken
    mov [r14+184],rax
    mov qword ptr [r14+2000],9
    call pick_range
    jnc .Lbroken
    mov qword ptr [r14+2000],10
    call make_tables
    mov r8,window
    call leaf
    cmp qword ptr [rdi],0
    jne .Lbroken
    mov qword ptr [r14+2000],11
    test rbp,rbp
    jz .Lbroken
    mov rax,[rbp+32]
    mov [r14+1536],rax
    mov rax,[rbp+40]
    mov [r14+1576],rax
    mov eax,[rbp+68]
    mov [r14+1544],rax
    mov eax,[rbp+72]
    mov [r14+1552],rax
    mov eax,[rbp+96]
    mov [r14+1560],rax
    mov eax,[rbp+76]
    mov [r14+1584],rax
    mov rax,[rbp+16]
    mov [r14+1608],rax
    mov ecx,[r14+2008]
    mov rax,[rbp+32]
    add rax,[rbp+40]
    jc .Lbroken
    dec rax
    shr rax,cl
    jnz .Lbroken
    mov qword ptr [r14+2000],12
    mov eax,4
    lea rcx,[r14+1536]
    mov edx,128
    call evaluate
    jnc .Lbroken
    get base
    mov [r14+1952],rax
    mov r8,rax
    get span
    mov [r14+1960],rax
    mov r8,[r14+1952]
    mov r9,rax
    cmp r9,2251
    ja .Lbroken
    cmp r9,2
    jb .Lbroken
    call validate_span
    jnc .Lbroken
    get vpag
    cmp rax,2304
    ja .Lbroken
    test rax,rax
    jz .Lbroken
    mov [r14+1968],rax
    mov qword ptr [r14+2000],13
    mov r8,worldBase
    mov r9,[r14+1960]
    call reserve
    mov r8,videoBase
    mov r9,[r14+1968]
    call reserve
    call prepare_panel
    mov qword ptr [r14+2000],0
.Lbroken:
    cmp qword ptr [r14+112],0
    je .Lafter
    lea rdx,[rip+receive]
    mov rsp,[r14+112]
    mov rax,[r14+2000]
    add rsp,40
    pop r15
    pop r14
    pop r13
    pop r12
    pop rdi
    pop rsi
    pop rbp
    pop rbx
    ret
reserve:
    call leaf
    cmp qword ptr [rdi],0
    jne .Lbroken
    add r8,4096
    dec r9
    jnz reserve
    ret
pick_range:
    mov rax,[r14+184]
    mov rcx,[r14]
    mov rdx,[r14+8]
    add rdx,16
    call evaluate
    jnc .LnoRange
    get lowB
    mov [r14+1640],rax
    get base
    mov [r14+136],rax
    mov [r14+1632],rax
    get span
    mov [r14+144],rax
    get rate
    mov [r14+152],rax
    get next
    mov [r14+160],rax
    cmp rax,3
    jb .LnoRange
    cmp rax,31
    ja .LnoRange
    shl eax,4
    cmp qword ptr [r15+rax+409600+sections],0
    je .LnoRange
    cmp qword ptr [r14+152],100000
    jb .LnoRange
    cmp qword ptr [r14+152],10000000
    ja .LnoRange
    jmp validate_range
.LnoRange:
    clc
    ret
