.balign 4096
supervisor:
.text
.macro say label
    lea rsi,[rip+.Lmsg_\label]
    call puts
.endm
.macro field label,source
    mov rdi,\source
    say \label
    call hex
.endm
puts:
    lodsb
    test al,al
    jz .LputDone
    call put
    jmp puts
put:
    mov ah,al
    mov dx,0x3fd
    mov ecx,65536
.LtxWait:
    in al,dx
    test al,32
    jnz .LwriteChar
    loop .LtxWait
    ret
.LwriteChar:
    mov al,ah
    mov dx,0x3f8
    out dx,al
.LputDone:
    ret
hex:
    lea rsi,[rip+.Ldigits]
    mov r8d,16
.LputDigit:
    rol rdi,4
    mov eax,edi
    and eax,15
    mov al,[rsi+rax]
    call put
    dec r8d
    jnz .LputDigit
    ret
.Lmsg_header: .asciz "Core"
.Lmsg_base:   .asciz " BASE="
.Lmsg_old:    .asciz " OLD_CR3="
.Lmsg_map:    .asciz " MAP="
.Lmsg_root:   .asciz " CR3="
.Lmsg_stack:  .asciz " RSP="
.Lmsg_code:   .asciz " STATUS="
.Lmsg_tries:  .asciz " TRIES="
.Lmsg_exitLine: .asciz "ExitBootServices"
.Lmsg_retry:  .asciz "Refresh map\r\n"
.Lmsg_badGraph: .asciz "STOP graph\r\n"
.Lmsg_unsupported: .asciz "STOP needs QEMU x64 TCG and xAPIC\r\n"
.Lmsg_refused: .asciz "STOP before exit\r\n"
.Lmsg_stale: .asciz "STOP map or exit\r\n"
.Lmsg_stopped: .asciz "STOP after exit\r\n"
.Lmsg_eol: .asciz "\r\n"

.macro number label,source
    mov rdi,\source
    say \label
    mov rax,rdi
    call decimal
.endm
decimal:
    xor r8d,r8d
    mov r9d,10
.LdivTen:
    xor edx,edx
    div r9
    push rdx
    inc r8d
    test rax,rax
    jnz .LdivTen
.LemitDigit:
    pop rax
    add al,48
    call put
    dec r8d
    jnz .LemitDigit
    ret
