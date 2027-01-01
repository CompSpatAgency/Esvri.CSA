.macro get name
    mov eax,[rip+.Lkey_\name]
    call .LscalarPort
    jnc .Lbroken
.endm
.irp key,base,span,rate,next,lowB,vpag,make,char,gate
.Lkey_\key: .ascii "\key"
.endr
.LscalarPort:
    call .Lfind
    jnc .LnotScalar
    cmp dword ptr [rdx+32],-1
    jne .LnotScalar
    mov rax,[rdx+40]
    mov rax,[rax]
    stc
    ret
.LnotScalar:
    clc
    ret

evaluate:
    test rax,rax
    jz .LmissingVisit
    cmp rax,31
    ja .LmissingVisit
    shl eax,4
    mov r8,[r15+rax+409600+sections]
    mov r9,[r15+rax+409600+sections+8]
    test r8,r8
    jz .LmissingVisit
    push rax
    call loom
    pop rcx
    shr ecx,4
    cmp ecx,4
    jb .LreturnVisit
    call .LvisitWorld
.LreturnVisit:
    cmp eax,1
    jne .LmissingVisit
    stc
    ret
.LmissingVisit:
    clc
    ret
.Lindex:
    mov rsi,[r14+book]
    mov rdi,[r14+bookEnd]
    xor ebx,ebx
.LbeginLine:
    cmp rsi,rdi
    je .Llast
    lea rax,[rsi+7]
    cmp rax,rdi
    ja .Lbody
    cmp word ptr [rsi],0x3a3a
    jne .Lbody
    cmp byte ptr [rsi+6],10
    jne .Lbroken
    test rbx,rbx
    jz .LsectionId
    mov rax,rsi
    sub rax,[rbx]
    jz .Lbroken
    mov [rbx+8],rax
.LsectionId:
    add rsi,2
    mov ecx,4
    xor edx,edx
.LparseId:
    movzx eax,byte ptr [rsi]
    inc rsi
    sub eax,48
    cmp eax,9
    ja .Lbroken
    imul edx,edx,10
    add edx,eax
    loop .LparseId
    test edx,edx
    jz .Lbroken
    cmp edx,31
    ja .Lbroken
    shl edx,4
    lea rbx,[r14+rdx+sections]
    cmp qword ptr [rbx],0
    jne .Lbroken
    inc rsi
    mov [rbx],rsi
    jmp .LbeginLine
.Lbody:
    test rbx,rbx
    jz .Lbroken
.LskipLine:
    cmp rsi,rdi
    je .Lbroken
    lodsb
    cmp al,10
    jne .LskipLine
    jmp .LbeginLine
.Llast:
    test rbx,rbx
    jz .Lbroken
    sub rdi,[rbx]
    jz .Lbroken
    mov [rbx+8],rdi
    ret

# Keep the last 64 world visits in RAM. A clock request starts each chain.
# Each row holds the serviced tick, source section, destination and reader result.
.LvisitWorld:
    lea rdx,[r15+409600]
    mov r8,[rdx+1744]
    and r8d,63
    shl r8d,5
    lea r8,[rdx+r8+2048]
    mov r9,[rdx+1760]
    mov [r8],r9
    mov r9,[rdx+1752]
    mov [r8+8],r9
    mov [r8+16],rcx
    mov [r8+24],rax
    mov [rdx+1752],rcx
    inc qword ptr [rdx+1744]
    ret
