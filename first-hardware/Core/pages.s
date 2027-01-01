.text
.set nx,0x8000000000000000

# Initial mappings. The world gets its pages after the switch.
make_tables:
    lea rax,[r14+tables]
    mov [r14+56],rax
    add rax,4096
    mov [r14+120],rax
    mov r8,[r14+72]
    mov r9,[r14+80]
    mov r10d,1
    call identity
    mov r8,r15
    mov r9d,104
    mov r10,nx+3
    call identity
    mov r9d,48
    mov r10,nx+1
    call identity
    mov r9d,24
    mov r10,nx+3
    call identity
    add r8,4096
    mov r9d,8
    call identity
    add r8,4096
    mov r9d,7
    call identity
    # Private reader, section copy, guard and stack for the world.
    mov r9d,101
    call identity
    mov r9d,16
    mov r10,nx+1
    call identity
    add r8,4096
    mov r9d,4
    mov r10,nx+3
    call identity
    mov r9d,64
    call identity
    mov r8d,0xfee00000
    mov r9d,1
    mov r10,nx+27
    call identity
    ret
identity:
    test r9,r9
    jz .Lbroken
.LsamePage:
    mov rax,r8
    shr rax,32
    jnz .Lbroken
    call leaf
    cmp qword ptr [rdi],0
    jne .Lbroken
    mov rax,r8
    or rax,r10
    mov [rdi],rax
    add r8,4096
    dec r9
    jnz .LsamePage
    ret

# R8 is the virtual address. The table pool ends at the stack guard.
leaf:
    mov rdi,[r14+56]
    mov ecx,39
.LtableLevel:
    mov rax,r8
    shr rax,cl
    and eax,511
    lea rdi,[rdi+rax*8]
    cmp cl,12
    je .LleafDone
    mov rax,[rdi]
    test rax,rax
    jnz .Lbranch
    mov rax,[r14+120]
    lea rdx,[r14+guard]
    cmp rax,rdx
    jae .Lbroken
    add qword ptr [r14+120],4096
    or rax,7
    mov [rdi],rax
.Lbranch:
    and rax,-4096
    mov rdi,rax
    sub ecx,9
    jmp .LtableLevel
.LleafDone:
    ret

# The graph chooses a range. The writer checks the actual descriptor again.
validate_range:
    mov r8,[r14+136]
    test r8d,4095
    jnz .Linvalid
    cmp r8,0x100000
    jb .Linvalid
    mov r9,[r14+144]
    cmp r9,2
    jb .Linvalid
    cmp r9,256
    ja .Linvalid
validate_span:
    shl r9,12
    add r9,r8
    jc .Linvalid
    mov edx,0xfee00000
    cmp r9,rdx
    ja .Linvalid
    lea rsi,[r14+mapArea+16]
    mov rcx,[r14+48]
    xor r10d,r10d
.LcheckDescriptor:
    mov rax,[rsi+24]
    mov rdx,rax
    shr rdx,52
    jnz .Linvalid
    shl rax,12
    add rax,[rsi+8]
    jc .Linvalid
    cmp rax,r8
    jbe .LskipDescriptor
    cmp [rsi+8],r9
    jae .LskipDescriptor
    cmp [rsi+8],r8
    ja .Linvalid
    cmp rax,r9
    jb .Linvalid
    cmp dword ptr [rsi],7
    jne .Linvalid
    test qword ptr [rsi+32],8
    jz .Linvalid
    bt qword ptr [rsi+32],63
    jc .Linvalid
    inc r10d
.LskipDescriptor:
    add rsi,[r14+24]
    dec rcx
    jnz .LcheckDescriptor
    cmp r10d,1
    jne .Linvalid
    stc
    ret
.Linvalid:
    clc
    ret

attach_ledger:
    mov r8,window
    call leaf
    mov [r14+224],rdi
    mov rdx,[r14+136]
    call attach
    mov r12,window
    mov rax,[r14+144]
    dec rax
    mov [r12+32],rax
    mov rax,[r14+136]
    mov [r12+40],rax
    ret

# The first page holds the ledger. Every loan has its own 4 KiB slot.
attach:
    cmp qword ptr [rdi],0
    jne .Lafter
    bts rdx,63
    or rdx,3
    mov [rdi],rdx
    invlpg [r8]
    mov rdi,r8
    mov ecx,512
    xor eax,eax
    rep stosq
    ret
detach:
    test byte ptr [rdi],1
    jz .Lafter
    push rdi
    mov rdi,r8
    mov ecx,512
    xor eax,eax
    rep stosq
    pop rdi
    mov [rdi],rax
    invlpg [r8]
    ret
