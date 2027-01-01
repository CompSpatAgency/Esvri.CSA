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
    lea rax,[r14+360448]
    mov [r8+164],rax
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
    mov byte ptr [r14+clockIdt+8*16+4],1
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

    mov edx,clockBase
    mov eax,[rdx+0x30]
    test al,0xf0
    jz .LclockNo
    shr eax,16
    cmp al,3
    jb .LclockNo
    mov dword ptr [rdx+0x320],0x10000
    mov dword ptr [rdx+0x380],0
    # Leave NMI routing alone. Block the legacy ExtINT route only.
    mov eax,[rdx+0x350]
    and eax,0x700
    cmp eax,0x700
    jne 1f
    or dword ptr [rdx+0x350],0x10000
1:
    mov dword ptr [rdx+0x080],0
    mov dword ptr [rdx+0x0f0],0x1ff
    mov dword ptr [rdx+0x3e0],3
    mov dword ptr [rdx+0x320],0x20000+clockVector
    mov eax,[rdx+0x320]
    and eax,0x700ff
    cmp eax,0x20000+clockVector
    jne .LclockNo
    mov eax,[rdx+0x3e0]
    and eax,11
    cmp eax,3
    jne .LclockNo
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

.LclockTick:
    push r14
    push rax
    call find_core
    mov eax,clockBase
    test dword ptr [rax+0x120],1
    jz .LclockFault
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
    call find_core
    mov qword ptr [r14+2024],99
    jmp stop
clock_wait:
    mov r8,[r14+clockTicks]
    rdtsc
    shl rdx,32
    or rax,rdx
    mov r9,rax
    mov r10d,65536
.LwaitBatch:
    mov ecx,1024
.LwaitNext:
    sti
    pause
    cli
    cmp [r14+clockTicks],r8
    ja 1f
    loop .LwaitNext
    rdtsc
    shl rdx,32
    or rax,rdx
    sub rax,r9
    shr rax,34
    jnz .Lafter
    dec r10d
    jnz .LwaitBatch
    jmp .Lafter
1:  ret
