.intel_syntax noprefix
.text
.set clockGdt, 4096
.set clockIdt, 8192
.set clockTicks, 128
.set clockBase, 0xfee00000
.set clockVector, 0x40

# A timer may interrupt either side of the gate.
clock_init:
    cli
    cmp eax,100000
    jb .LclockNo
    cmp eax,10000000
    ja .LclockNo
    mov r10d,eax
    push rbx
    mov eax,1
    cpuid
    pop rbx
    test edx,1<<9
    jz .LclockNo
    mov ecx,0x1b
    rdmsr
    test edx,edx
    jnz .LclockNo
    and eax,0xfffffc00
    cmp eax,clockBase+0x800
    jne .LclockNo

    jmp .LtimerSetup

install_tables:
    lea r8,[r14+clockGdt]
    mov qword ptr [r8],0
    mov rax,0x00af9b000000ffff
    mov [r8+8],rax
    mov rax,0x00cf93000000ffff
    mov [r8+16],rax
    mov rax,0x00affb000000ffff
    mov [r8+24],rax
    mov rax,0x00cff3000000ffff
    mov [r8+32],rax
    lea rax,[r8+128]
    mov word ptr [r8+40],103
    mov [r8+42],ax
    shr rax,16
    mov [r8+44],al
    mov word ptr [r8+45],0x89
    shr rax,8
    mov [r8+47],al
    shr rax,8
    mov [r8+48],rax
    lea rax,[r14+kernelTop]
    mov [r8+132],rax
    mov word ptr [r8+230],104
    mov word ptr [r8+64],55
    mov [r8+66],r8
    lea r9,[r14+clockIdt]
    mov word ptr [r8+80],4095
    mov [r8+82],r9
    mov ecx,256
.LclockFill:
    lea rax,[rip+.LclockFault]
    call .LclockGate
    add r9,16
    loop .LclockFill
    lea r9,[r14+clockIdt+16*clockVector]
    lea rax,[rip+.LclockTick]
    call .LclockGate
    lea r9,[r14+clockIdt+16*255]
    lea rax,[rip+.LclockSpurious]
    call .LclockGate
    .irp trap,0,1,5,6,7,10,11,12,16,17,19
        lea r9,[r14+clockIdt+16*\trap]
        lea rax,[rip+.Ltrap\trap]
        call .LclockGate
    .endr
    lea r9,[r14+clockIdt+16*13]
    lea rax,[rip+.Lprotection]
    call .LclockGate
    lea r9,[r14+clockIdt+16*14]
    lea rax,[rip+.LpageFault]
    call .LclockGate
    lea r9,[r14+clockIdt+16*128]
    lea rax,[rip+.LreturnGate]
    call .LclockGate
    mov byte ptr [r9+5],0xee
    lgdt [r8+64]
    lidt [r8+80]
    push 8
    lea rax,[rip+.LclockCs]
    push rax
    retfq
.LclockCs:
    mov ax,16
    mov ds,ax
    mov es,ax
    mov ss,ax
    xor eax,eax
    mov fs,ax
    mov gs,ax
    mov ax,40
    ltr ax
    ret
.LtimerSetup:

    # Mask the old PIC lines before opening the local timer.
    mov al,0xff
    out 0x21,al
    out 0xa1,al
    mov edx,clockBase
    mov dword ptr [rdx+0x320],0x10000
    mov dword ptr [rdx+0x380],0
    mov dword ptr [rdx+0x350],0x10000
    mov dword ptr [rdx+0x360],0x10000
    mov dword ptr [rdx+0x370],0x10000
    mov dword ptr [rdx+0x080],0
    mov dword ptr [rdx+0x0f0],0x1ff
    mov dword ptr [rdx+0x3e0],3
    mov dword ptr [rdx+0x320],0x20000+clockVector
    mov [rdx+0x380],r10d
    cmp [rdx+0x380],r10d
    jne .LclockNo
    stc
    ret
.LclockNo:
    clc
    ret

.LclockGate:
    mov [r9],ax
    mov dword ptr [r9+2],0x8e000008
    shr rax,16
    mov [r9+6],ax
    shr rax,16
    mov [r9+8],rax
    ret

clock_wait:
    push rax
    mov rax,[r14+clockTicks]
.LclockSleep:
    sti
    hlt
    cli
    cmp rax,[r14+clockTicks]
    je .LclockSleep
    pop rax
    ret

.LclockTick:
    push r14
    push rax
    call find_core
    inc qword ptr [r14+clockTicks]
    mov eax,clockBase
    mov dword ptr [rax+0xb0],0
    test byte ptr [rsp+24],3
    jz .LtickDone
    mov rax,[r14+clockTicks]
    sub rax,[r14+1848]
    cmp rax,[r14+1816]
    jae .Lexpired
.LtickDone:
    pop rax
    pop r14
.LclockSpurious:
    iretq

.LclockFault:
    cli
    cld
    lea rsi,[rip+.LclockStopText]
.LclockReport:
    lodsb
    test al,al
    jz .LclockHalt
    out 0xe9,al
    mov ah,al
    mov dx,0x3fd
    mov ecx,65536
.LclockPoll:
    in al,dx
    test al,32
    jnz .LclockTx
    loop .LclockPoll
    jmp .LclockReport
.LclockTx:
    mov dx,0x3f8
    mov al,ah
    out dx,al
    jmp .LclockReport
.LclockHalt:
    hlt
    jmp .LclockHalt
.LclockStopText:
    .asciz "\r\nUnexpected interrupt. Stopped.\r\n"
