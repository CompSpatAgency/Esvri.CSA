# The 8042 flag alone tells us nothing about an attached keyboard.
.section .rdata,"a"
acpi20: .quad 0x11d3e4f18868e871,0x81883cc7800022bc
.text
observe_board:
    mov r13,[rip+plan+104]
    lea r13,[r13+409600+221184]
    mov qword ptr [r13],0
    mov qword ptr [r13+8],1
    mov rax,[rip+system_table_saved]
    cmp dword ptr [rax+12],120
    jb .Labsent
    mov rcx,[rax+104]
    test rcx,rcx
    jz .Labsent
    cmp rcx,256
    ja .Labsent
    mov rsi,[rax+112]
    test rsi,rsi
    jz .Labsent
    xor ebp,ebp
1:  mov rax,[rsi]
    cmp rax,[rip+acpi20]
    jne 2f
    mov rax,[rsi+8]
    cmp rax,[rip+acpi20+8]
    jne 2f
    test rbp,rbp
    jnz .Labsent
    mov rbp,[rsi+16]
    test rbp,rbp
    jz .Labsent
2:  add rsi,24
    loop 1b
    mov qword ptr [r13+8],2
    mov edx,36
    call .LacpiRange
    jnc .Labsent
    mov rax,0x2052545020445352
    cmp [rbp],rax
    jne .Labsent
    cmp byte ptr [rbp+15],2
    jb .Labsent
    cmp dword ptr [rbp+20],36
    jne .Labsent
    mov ecx,20
    call .Lsum
    jnz .Labsent
    mov ecx,36
    call .Lsum
    jnz .Labsent
    mov qword ptr [r13+8],3
    mov rbp,[rbp+24]
    call .Ltable
    jnc .Labsent
    cmp dword ptr [rbp],0x54445358
    jne .Labsent
    mov r14d,[rbp+4]
    sub r14d,36
    jbe .Labsent
    cmp r14d,2048
    ja .Labsent
    test r14d,7
    jnz .Labsent
    lea r15,[rbp+36]
    xor edi,edi
    mov qword ptr [r13+8],4
3:  mov rbp,[r15]
    mov edx,36
    call .LacpiRange
    jnc .Labsent
    cmp dword ptr [rbp],0x50434146
    jne 4f
    test rdi,rdi
    jnz .Labsent
    mov rdi,rbp
4:  add r15,8
    sub r14d,8
    jnz 3b
    mov qword ptr [r13+8],5
    mov rbp,rdi
    call .Ltable
    jnc .Labsent
    cmp dword ptr [rbp+4],116
    jb .Labsent
    cmp byte ptr [rbp+8],3
    jb .Labsent
    test dword ptr [rbp+112],1<<20
    jnz .Labsent
    movzx eax,word ptr [rbp+109]
    mov [r13],rax
    mov qword ptr [r13+8],0
.Labsent:
    ret
.Ltable:
    mov edx,36
    call .LacpiRange
    jnc .LbadTable
    mov edx,[rbp+4]
    cmp edx,36
    jb .LbadTable
    cmp edx,65536
    ja .LbadTable
    call .LacpiRange
    jnc .LbadTable
    mov ecx,[rbp+4]
    call .Lsum
    jnz .LbadTable
    stc
    ret
.Lsum:
    mov rsi,rbp
    xor eax,eax
1:  add al,[rsi]
    inc rsi
    loop 1b
    test al,al
    ret
.LacpiRange:
    cmp rbp,4096
    jb .LbadTable
    mov r8,rbp
    mov r9,rdx
    add r9,rbp
    jc .LbadTable
    mov rax,r9
    shr rax,47
    jnz .LbadTable
    call covering
    jnc .LbadTable
    mov eax,[rsi]
    sub eax,9
    cmp eax,1
    ja .LbadTable
    test dword ptr [rsi+32],0x2000
    jnz .LbadTable
    stc
    ret
.LbadTable:
    clc
    ret
