.intel_syntax noprefix
.bss
.balign 16
receipt:
    .zero 960
.text
.global reach
.extern catena_load
reach:
    sub rsp,56
    mov r12,rcx
    mov r13,rdx
    cld
    call .Luart
    lea rsi,[rip+.Lstart]
    call .Lputs
    mov rcx,r12
    mov rdx,r13
    lea r8,[rip+receipt]
    call catena_load
    mov r14, rax
    lea rsi, [rip + .Lresult]
    call .Lputs
    mov r15d, 16
    lea rsi, [rip + .Ldigits]
.Lhex:
    rol r14, 4
    mov eax, r14d
    and eax, 15
    mov al, [rsi + rax]
    call .Lputc
    dec r15d
    jnz .Lhex
    lea rsi, [rip + .Leol]
    call .Lputs
    cmp r14,1
    jne .Lstop

    # Disable the watchdog before the last memory map.
    mov rax,[r13+96]
    xor ecx,ecx
    mov edx,0x10000
    xor r8d,r8d
    xor r9d,r9d
    call [rax+256]
    mov rdx,0x8000000000000003
    cmp rax,rdx
    je .LentryReady
    test rax,rax
    jnz .Lbad
.LentryReady:
    lea rbx,[rip+receipt]
    cmp qword ptr [rbx+8],2
    jne .Lbad
    lea rsi,[rbx+48]
    lea rdi,[rsi+56]
    cmp qword ptr [rsi+48],5
    je .Lpair
    xchg rsi,rdi
.Lpair:
    cmp qword ptr [rsi+48],5
    jne .Lbad
    cmp qword ptr [rdi+48],6
    jne .Lbad
    cmp qword ptr [rdi+24],0
    jne .Lbad
    cmp qword ptr [rdi+32],1290240
    jb .Lbad

    # The code moves as one piece. Its work area can land anywhere.
    mov rax,[rbx]
    sub rax,[rsi+8]
    jc .Lbad
    cmp rax,[rsi+24]
    jae .Lbad
    add rax,[rsi]
    jc .Lbad
    mov rbp,[rsi+40]
    mov rsi,[rsi]
    mov rcx,r13
    mov rdx,[rdi]
    mov r8,[rbx+944]
    mov r9,[rbx+952]
    call rax
    jmp .Lstop
.Lbad:
    lea rsi,[rip+.Lfailed]
    call .Lputs
.Lstop:
    cli
    hlt
    jmp .Lstop
.Luart:
    mov dx, 0x3f9
    xor eax, eax
    out dx, al
    mov dx, 0x3fb
    mov al, 0x80
    out dx, al
    mov dx, 0x3f8
    mov al, 1
    out dx, al
    inc dx
    xor eax, eax
    out dx, al
    mov dx, 0x3fb
    mov al, 3
    out dx, al
    ret

.Lputs:
    lodsb
    test al, al
    jz .Lret
    call .Lputc
    jmp .Lputs
.Lputc:
    mov r8b, al
    mov dx, 0x3fd
    mov ecx, 65536
.Lready:
    in al, dx
    test al, 0x20
    jnz .Lsend
    loop .Lready
    ret
.Lsend:
    mov dx, 0x3f8
    mov al, r8b
    out dx, al
.Lret:
    ret

.Lstart:  .asciz "\r\nEsvri / Catena Loom\r\n"
.Lfailed: .asciz "Stopped before Core.\r\n"
.Lresult: .asciz "Load "
.Leol:    .asciz "\r\n"
.Ldigits: .ascii "0123456789ABCDEF"
