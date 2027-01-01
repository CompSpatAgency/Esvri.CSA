.text
run:
    # COM1 belongs to this guest. No firmware console after exit.
    mov dx,0x3fb
    mov al,0x80
    out dx,al
    mov dx,0x3f8
    mov al,1
    out dx,al
    inc dx
    xor eax,eax
    out dx,al
    mov dx,0x3fb
    mov al,3
    out dx,al
    mov dx,0x3f9
    xor eax,eax
    out dx,al
    mov dx,0x3fa
    mov al,7
    out dx,al
    say owned
    field page,[r14+136]
    number span,[r14+144]
    number timer,[r14+152]
    say eol
    say commands
    call key_init
    jnc .LnoKeyboard
.Lsleep:
    # An IRQ can follow IRET before CLI. Drain every delivered tick in order.
    mov rax,[r14+128]
    cmp rax,[r12]
    je .LneedTick
    inc qword ptr [r14+240]
    jmp .Lpending
.LneedTick:
    call clock_wait
.Lpending:
    inc qword ptr [r12]
    call key_poll
    mov [r12+4088],rax
    mov [r14+1648],rax
    mov dx,0x3fd
    in al,dx
    test al,1
    jz .Lsilent
    mov dx,0x3f8
    in al,dx
    movzx eax,al
    jmp .Lgot
.Lsilent:
    xor eax,eax
.Lgot:
    mov [r12+8],rax
    mov qword ptr [r14+quiet],1
    cmp qword ptr [r12],1
    jne .Lcompute
    mov qword ptr [r14+quiet],0
.Lcompute:
    # Keep the serviced tick and caller while the graph chooses what follows.
    mov rax,[r12]
    mov [r14+1760],rax
    mov rax,[r14+160]
    mov [r14+1752],rax
    cmp rax,3
    jb .Lafter
    mov rcx,r12
    mov edx,4096
    call evaluate
    jnc .Lafter
    lea rsi,[rip+.Lrequests]
    xor ebp,ebp
.LresultField:
    mov eax,[rsi+rbp*4]
    call .LscalarPort
    jnc .Lafter
    mov [r14+1024+rbp*8],rax
    inc ebp
    cmp ebp,9
    jne .LresultField
    lea r13,[r14+1024]
    mov rax,[r13+56]
    cmp rax,3
    jb .Lafter
    cmp rax,31
    ja .Lafter
    shl eax,4
    cmp qword ptr [r14+rax+sections],0
    je .Lafter
    mov rax,[r13+8]
    or rax,[r13+16]
    or rax,[r13+24]
    cmp rax,1
    ja .Lafter
    mov rax,[r12+56]
    add rax,[r13+24]
    cmp rax,[r13+32]
    jne .Lafter
    mov rbx,[r12+16]
    mov r9,[r13]
    cmp r9,[r12+32]
    ja .Lafter
    mov rax,rbx
    shl rax,12
    add rax,[r12+40]
    cmp rax,[r13+40]
    jne .Lafter
    mov rax,r9
    shl rax,12
    add rax,[r12+40]
    cmp rax,[r13+48]
    jne .Lafter
    cmp r9,rbx
    je .Lrecord
    cmp qword ptr [r13+24],1
    jne .Lafter
    mov rdi,[r14+224]
    cmp r9,rbx
    jb .LreturnPage
    inc rbx
    cmp r9,rbx
    jne .Lafter
    lea rdi,[rdi+rbx*8]
    shl rbx,12
    lea r8,[r12+rbx]
    mov rdx,[r13+48]
    call attach
    mov rax,[r12]
    mov [r8],rax
    mov rax,[r13+32]
    mov [r8+8],rax
    mov rax,[r13+40]
    mov [r8+16],rax
    mov rax,[r13+48]
    mov [r8+24],rax
    jmp .Lrecord
.LreturnPage:
    inc r9
    cmp r9,rbx
    jne .Lafter
    lea rdi,[rdi+rbx*8]
    shl rbx,12
    lea r8,[r12+rbx]
    mov rax,[r8+16]
    cmp rax,[r13+48]
    jne .Lafter
    mov rax,[r8+24]
    cmp rax,[r13+40]
    jne .Lafter
    call detach
.Lrecord:
    mov rax,[r13]
    mov [r12+16],rax
    mov rax,[r13+8]
    mov [r12+24],rax
    mov rax,[r13+16]
    mov [r12+48],rax
    mov rax,[r13+32]
    mov [r12+56],rax
    mov rax,[r13+56]
    mov [r14+160],rax
    mov rax,[r13+64]
    test rax,rax
    jz .LnoWork
    call world_visit
    lea r13,[r14+1024]
.LnoWork:
    cmp qword ptr [r13+24],0
    je .Lsleep
    # Last 64 events, 48 bytes each, indexed by sequence.
    mov rax,[r12+56]
    and eax,63
    imul eax,eax,48
    lea rdi,[r12+64+rax]
    mov rax,[r12+56]
    stosq
    mov rax,[r12]
    stosq
    mov rax,[r12+8]
    stosq
    mov rax,[r13+40]
    stosq
    mov rax,[r13+48]
    stosq
    mov rax,[r12+24]
    stosq
    say event
    number tick,[r12]
    number used,[r12+16]
    field top,[r13+48]
    number pause,[r12+24]
    say eol
    jmp .Lsleep

.Lrequests: .ascii "liveholdmodeemitmarkfromintonextwork"
.Lmsg_owned: .asciz "Memory"
.Lmsg_page: .asciz " PAGE="
.Lmsg_span: .asciz " PAGES="
.Lmsg_timer: .asciz " COUNT="
.Lmsg_commands: .asciz "Serial controls    P pause/resume loans    + claim    - release    ? status\r\n"
.Lmsg_event: .asciz "EVENT"
.Lmsg_tick: .asciz " IRQ="
.Lmsg_used: .asciz " HELD="
.Lmsg_top: .asciz " TOP="
.Lmsg_pause: .asciz " PAUSED="
