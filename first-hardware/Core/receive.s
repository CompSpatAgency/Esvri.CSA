.text
prepare_panel:
    mov rax,[r14+1960]
    mov [r14+1624],rax
    mov r9,[r14+1968]
    mov [r14+1680],r9
    mov r8,videoBase
    mov r10,[r14+1536]
    bts r10,63
    or r10,27
1:  call leaf
    cmp qword ptr [rdi],0
    jne .Lbroken
    mov [rdi],r10
    add r10,4096
    add r8,4096
    dec r9
    jnz 1b
    ret

receive:
    cli
    cld
    lea rsp,[r14+stackEnd]
    mov qword ptr [r14+112],0
    mov qword ptr [r14+40],0
    xor ebp,ebp
    xor ebx,ebx
    xor r12d,r12d
    xor r13d,r13d
    call install_tables
    mov ecx,0xc0000080
    rdmsr
    bts eax,11
    btr eax,0
    wrmsr
    mov eax,1
    cpuid
    test edx,1<<11
    jz 1f
    mov ecx,0x174
    xor eax,eax
    xor edx,edx
    wrmsr
1:  mov rax,cr0
    bts rax,16
    mov cr0,rax
    mov rax,cr4
    btr rax,7
    mov cr4,rax
    mov rax,[r14+56]
    mov cr3,rax
    mov rax,cr3
    cmp rax,[r14+56]
    jne stop
    mov [r14+200],rax
    mov [r14+216],rsp
    mov rax,cr0
    bt eax,16
    jnc stop
    mov ecx,0xc0000080
    rdmsr
    bt eax,11
    jnc stop
    call panel_ready
    mov qword ptr [r14+2024],1
    call label
    mov rbx,[r14+136]
    mov rbp,[r14+144]
    call pick_range
    jnc .Lafter
    cmp rbx,[r14+136]
    jne .Lafter
    cmp rbp,[r14+144]
    jne .Lafter
    lea rdi,[r14+sections+16]
    mov ecx,4
    xor eax,eax
    rep stosq
    call attach_ledger
    mov qword ptr [r14+2024],2
    call label
    mov rax,[r14+152]
    call clock_init
    jnc .Lafter
    mov qword ptr [r14+2024],20
    call label
    call clock_wait
    call clock_wait
    cmp qword ptr [r14+128],2
    jb .Lafter
    mov qword ptr [r14+2024],3
    call label
    xor eax,eax
    call turn
    cmp eax,1
    jne .Lafter
    cmp qword ptr [r14+1896],7
    jne .Lafter
    cmp qword ptr [r14+1664],1
    jne .Lafter
    mov qword ptr [r14+2024],4
    call label
    call start_input
.LnextPulse:
    call clock_wait
    call sample_input
    call turn
    cmp eax,2
    je .Lafter
    test eax,eax
    jz .Lheartbeat
    call record_action
    jmp .Lredraw
.Lheartbeat:
    test byte ptr [r14+128],3
    jnz .LnextPulse
.Lredraw:
    call label
    jmp .LnextPulse
.Lafter:
    cli
stop:
    hlt
    jmp stop

# Leave the last action up until another tap is accepted.
label:
    cld
    lea rdi,[r14+217088]
    mov rsi,rdi
    mov rax,0x004520314b203552
    mov [rdi],rax
    add rdi,7
    mov eax,[r14+192]
    call .LhudDigits
    mov word ptr [rdi],0x5320
    add rdi,2
    mov eax,[r14+2024]
    call .LhudDigits
    mov word ptr [rdi],0x5420
    add rdi,2
    mov eax,[r14+128]
    and eax,0xffff
    call .LhudDigits
    mov word ptr [rdi],0x4620
    add rdi,2
    movzx eax,word ptr [r14+1664]
    call .LhudDigits
    mov byte ptr [rdi],0
    lea rdi,[r14+217152]
    mov byte ptr [rdi],'D'
    inc rdi
    mov eax,[r14+221184+8]
    test eax,eax
    jnz 1f
    mov eax,[r14+221184]
    shr eax,1
    and eax,1
    jmp 2f
1:  inc eax
2:  call .LhudDigits
    mov word ptr [rdi],0x5020
    add rdi,2
    movzx eax,byte ptr [r14+io+16]
    call .LhudDigits
    mov word ptr [rdi],0x4b20
    add rdi,2
    movzx eax,byte ptr [r14+io+128]
    call .LhudDigits
    mov word ptr [rdi],0x4220
    add rdi,2
    movzx eax,word ptr [r14+io+136]
    call .LhudDigits
    cmp qword ptr [r14+io+264],0
    je .LdrawBadge
    mov word ptr [rdi],0x4120
    add rdi,2
    movzx eax,word ptr [r14+io+224]
    call .LhudDigits
    mov byte ptr [rdi],'/'
    inc rdi
    movzx eax,word ptr [r14+io+232]
    call .LhudDigits
    mov word ptr [rdi],0x4820
    add rdi,2
    movzx eax,word ptr [r14+io+256]
    call .LhudDigits
.LdrawBadge:
    mov byte ptr [rdi],0
    mov rbp,[r14+1560]
    shl rbp,2
    imul rax,rbp,12
    mov r8,videoBase
    add r8,rax
    mov rax,[r14+1544]
    lea r8,[r8+rax*4-368*4]
    mov rbx,r8
    call .LbadgeRow
    imul rax,rbp,22
    lea r8,[rbx+rax]
    lea rsi,[r14+217152]
.LbadgeRow:
    mov r9,r8
    mov edx,22
1:  mov rdi,r9
    mov ecx,360
    mov eax,0x152931
    rep stosd
    add r9,rbp
    dec edx
    jnz 1b
    imul rax,rbp,4
    lea r8,[r8+rax+32]
    mov r13d,28
2:  lodsb
    test al,al
    jz 9f
    lea rdx,[rip+.LhudFont]
3:  cmp byte ptr [rdx],0
    je 8f
    cmp [rdx],al
    je 4f
    add rdx,8
    jmp 3b
4:  mov r9,r8
    mov r10d,7
5:  inc rdx
    mov al,[rdx]
    mov ecx,5
    mov rdi,r9
6:  test al,16
    jz 7f
    mov r11,0x00b4ead800b4ead8
    mov [rdi],r11
    mov [rdi+rbp],r11
7:  add rdi,8
    shl al,1
    loop 6b
    lea r9,[r9+rbp*2]
    dec r10d
    jnz 5b
8:  add r8,48
    dec r13d
    jnz 2b
9:  sfence
    ret
