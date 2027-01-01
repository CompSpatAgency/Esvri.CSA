.bss
.balign 4096
# The reader has the first 100 pages. R14 points here.
.zero userTop
.text
.set book,96
.set bookEnd,232
.set quiet,168
.set sections,256
.set mapArea,16384
.set graphArea,147456
.set tables,212992
.set guard,311296
.set stackEnd,380928
.global wake
wake:
    sub rsp,56
    cld
    mov r15,rdx
    lea r14,[r15+409600]
    mov [r14+72],rsi
    mov [r14+80],rbp
    mov [r14+88],rcx
    mov r13,[rcx+96]
    mov rax,[r13+232]
    mov [r14+176],rax
    mov [r14+112],rsp
    lea rdi,[r14+graphArea]
    mov [r14+book],rdi
    mov [r14+104],r9
    cmp r9,65536
    ja .Lbroken
    mov rcx,r9
    mov rsi,r8
    rep movsb
    mov [r14+bookEnd],rdi
    call .Lindex

    # QEMU TCG, 4-level paging, NX, local APIC in xAPIC mode.
    mov eax,0x40000000
    cpuid
    cmp ebx,0x54474354
    jne .Lmachine
    cmp ecx,0x43544743
    jne .Lmachine
    cmp edx,0x47435447
    jne .Lmachine
    mov eax,0x80000001
    cpuid
    bt edx,20
    jnc .Lmachine
    mov rax,cr4
    test eax,1<<9
    jz .Lmachine
    test eax,(1<<12)|(1<<17)
    jnz .Lmachine
    mov rax,cr0
    test eax,12
    jnz .Lmachine
    mov ecx,0x1b
    rdmsr
    and eax,0xfffffc00
    cmp eax,0xfee00800
    jne .Lmachine
    test edx,edx
    jnz .Lmachine
    mov rax,cr3
    mov [r14+64],rax
    call make_tables
    lea rax,[r14+mapArea]
    mov [r14],rax
    mov qword ptr [r14+40],-1
    say header
    field base,r14
    field old,[r14+64]
    field map,[r14]
    say eol

.LmapAgain:
    inc qword ptr [r14+192]
    cmp qword ptr [r14+192],4
    ja .LbadMap
    mov qword ptr [r14+8],131056
    lea rcx,[r14+8]
    lea rdx,[r14+mapArea+16]
    lea r8,[r14+16]
    lea r9,[r14+24]
    lea rax,[r14+32]
    mov [rsp+32],rax
    call [r13+56]
    test rax,rax
    jnz .LbadMap
    mov rax,[r14+8]
    cmp rax,131056
    ja .LbadMap
    mov rcx,[r14+24]
    cmp rcx,40
    jb .LbadMap
    xor edx,edx
    div rcx
    test rdx,rdx
    jnz .LbadMap
    mov [r14+48],rax
    mov [r14+mapArea],rcx
    mov [r14+mapArea+8],rax
    mov eax,1
    mov rcx,r14
    mov edx,256
    call evaluate
    jnc .Lbefore
    get next
    cmp rax,3
    jae .Lbefore
    mov [r14+184],rax
    call pick_range
    jnc .Lbefore
    mov rcx,r12
    mov rdx,[r14+16]
    call [r13+232]
    mov [r14+40],rax
    test rax,rax
    jz .Lours
    mov rdi,0x8000000000000002
    cmp rax,rdi
    jne .LbadMap
    say retry
    jmp .LmapAgain

.Lours:
    cli
    cld
    lea rsp,[r14+stackEnd]
    call install_tables
    xor r12d,r12d
    xor r13d,r13d
    # Enable NX. Leave SYSCALL and SYSENTER closed.
    mov ecx,0xc0000080
    rdmsr
    bts eax,11
    btr eax,0
    wrmsr
    mov ecx,0x174
    xor eax,eax
    xor edx,edx
    wrmsr
    mov rax,cr0
    bts rax,16
    mov cr0,rax
    mov rax,cr4
    btr rax,7
    mov cr4,rax
    mov rax,[r14+56]
    mov cr3,rax
    mov rax,cr3
    mov [r14+200],rax
    say exitLine
    field code,[r14+40]
    number tries,[r14+192]
    field root,[r14+200]
    field stack,rsp
    say eol
    mov [r14+216],rsp
    # Re-read the final map in our own address space.
    call pick_range
    jnc .Lafter
    # Retire the two entry points that accept firmware records.
    lea rdi,[r14+sections+16]
    mov ecx,4
    xor eax,eax
    rep stosq
    call attach_ledger
    mov rax,[r14+152]
    call clock_init
    jnc .Lafter
    jmp run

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

.Lbroken:
    say badGraph
    jmp .Lhalt
.Lmachine:
    say unsupported
    jmp .Lhalt
.Lbefore:
    say refused
    jmp .Lhalt
.LbadMap:
    say stale
    jmp .Lhalt
.Lafter:
    say stopped
.Lhalt:
    cli
    hlt
    jmp .Lhalt
