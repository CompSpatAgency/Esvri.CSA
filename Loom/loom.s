.intel_syntax noprefix
.bss
.balign 16
.Lspace:
    .zero 409600

.text
.global loom
.Lwords:
    .ascii "PLUSSUB_MUL_LT__SAMEBITSEITHREADRANGKEEPLEFTRGHTEVRYSOMESIZE"
    .ifdef CORE
    .ascii "QUOTSLT_ROOTREM_HIGH"
    .endif
.LwordEnd:
.Ldigits:
    .ascii "0123456789abcdef"
.text
loom:
    push rbp
    push rbx
    push rsi
    push rdi
    push r12
    push r13
    push r14
    push r15
    cld
    .ifndef CORE
    lea r15,[rip+.Lspace]
    .endif
    mov [r15],rcx
    mov [r15+8],rdx
    mov [r15+16],rsp
    test r9,r9
    jz .Lsyntax
    cmp r9,65536
    ja .Llimit
    mov rsi,r8
    add r8,r9
    jc .Lsyntax
    mov [r15+24],r8
    lea rdi,[r15+32]
    mov ecx,2044
    xor eax,eax
    rep stosq
    mov eax,0x657a6973
    call .Lallocate
    mov rcx,[r15+8]
    mov [rdx+48],rcx
    call .Lseed
.Lline:
    cmp rsi,[r15+24]
    je .Llink
    mov rdi,rsi
.Llf:
    cmp rdi,[r15+24]
    jae .Lsyntax
    movzx eax,byte ptr [rdi]
    inc rdi
    cmp al,10
    je .LlineEnd
    cmp al,32
    jb .Lsyntax
    cmp al,126
    ja .Lsyntax
    jmp .Llf
.LlineEnd:
    mov rbp,rdi
    sub rbp,rsi
    cmp ebp,1
    je .Lagain
    cmp byte ptr [rsi],35
    je .Lagain
    cmp byte ptr [rsi],33
    je .Lbind
    cmp byte ptr [rsi],58
    je .Lsection
    cmp dword ptr [r15+44],1
    jne .Lsyntax
    cmp ebp,21
    jne .Lsyntax
    cmp byte ptr [rsi+4],32
    jne .Lsyntax
    cmp byte ptr [rsi+7],32
    jne .Lsyntax
    cmp byte ptr [rsi+12],32
    jne .Lsyntax
    cmp byte ptr [rsi+17],32
    jne .Lsyntax
    mov eax,[rsi]
    mov ecx,eax
    or cl,32
    sub cl,97
    cmp cl,25
    ja .Lsyntax
    call .Lallocate
    mov eax,[rsi+8]
    mov [rdx+8],eax
    mov eax,[rsi+13]
    mov [rdx+12],eax
    movzx eax,word ptr [rsi+18]
    shl eax,16
    mov ax,[rsi+5]
    call .Lbinding
    jae .Lmissing
    mov eax,[r15+68+rcx*8]
    mov [rdx+4],eax
.Lagain:
    mov rsi,rdi
    jmp .Lline
.Lsection:
    cmp ebp,6
    jne .Lsyntax
    cmp dword ptr [rsi+1],0x4e49414d
    jne .Lsyntax
    inc dword ptr [r15+44]
    cmp dword ptr [r15+44],1
    jne .Lsyntax
    jmp .Lagain
.Lbind:
    cmp dword ptr [r15+44],0
    jne .Lsyntax
    cmp ebp,13
    jne .Lsyntax
    cmp byte ptr [rsi+1],32
    jne .Lsyntax
    cmp byte ptr [rsi+4],32
    jne .Lsyntax
    cmp byte ptr [rsi+7],32
    jne .Lsyntax
    movzx eax,word ptr [rsi+5]
    shl eax,16
    mov ax,[rsi+2]
    call .Lbinding
    jb .Lduplicate
    cmp ecx,32
    jae .Llimit
    mov [r15+64+rcx*8],eax
    mov eax,[rsi+8]
    lea r8,[rip+.Lwords]
    xor ebx,ebx
.Lword:
    cmp eax,[r8+rbx*4]
    je .LwordOK
    inc ebx
    cmp ebx,(.LwordEnd-.Lwords)/4
    jb .Lword
    jmp .Lmissing
.LwordOK:
    mov [r15+68+rcx*8],ebx
    inc dword ptr [r15+36]
    jmp .Lagain
.Lbinding:
    xor ecx,ecx
.Lscan:
    cmp ecx,[r15+36]
    jae .Labsent
    cmp [r15+64+rcx*8],eax
    je .Lfound
    inc ecx
    jmp .Lscan
.Lfound:
    stc
    ret
.Labsent:
    clc
    ret
.Lfind:
    xor ecx,ecx
    lea rdx,[r15+512]
.Llook:
    cmp ecx,[r15+32]
    jae .Labsent
    cmp [rdx],eax
    je .Lfound
    add rdx,64
    inc ecx
    jmp .Llook
.Lallocate:
    call .Lfind
    jb .Lduplicate
.Lnew:
    cmp ecx,192
    jae .Llimit
    inc dword ptr [r15+32]
    mov [rdx],eax
    shl ecx,11
    lea rcx,[r15+16384+rcx]
    mov [rdx+40],rcx
    ret
.Lseed:
    mov dword ptr [rdx+32],-1
    mov dword ptr [rdx+36],1
    lea rcx,[rdx+48]
    mov [rdx+40],rcx
    ret
.Lresolve:
    call .Lfind
    jb .Lresolved
    call .Lnew
    xor ecx,ecx
    mov r8d,4
.Lnumber:
    movzx r9d,al
    sub r9d,48
    cmp r9d,9
    ja .Lmissing
    imul ecx,ecx,10
    add ecx,r9d
    shr eax,8
    dec r8d
    jnz .Lnumber
    mov [rdx+48],rcx
    call .Lseed
.Lresolved:
    ret
.Llink:
    mov eax,0x6b636162
    call .Lfind
    jnc .Lmissing
    mov [r15+48],rdx
    mov ebp,[r15+32]
    dec ebp
    lea rbx,[r15+576]
    mov edi,ebp
.Lwire:
    mov eax,[rbx+8]
    call .Lresolve
    mov [rbx+16],rdx
    mov eax,[rbx+12]
    call .Lresolve
    mov [rbx+24],rdx
    add rbx,64
    dec edi
    jnz .Lwire
.Lpass:
    mov esi,[r15+40]
    mov edi,ebp
    lea rbx,[r15+576]
.Ltry:
    cmp dword ptr [rbx+36],0
    jne .Lskip
    mov rax,[rbx+16]
    mov rdx,[rbx+24]
    mov ecx,[rax+36]
    and ecx,[rdx+36]
    jz .Lskip
    mov ecx,[r15+40]
    mov [r15+12800+rcx*8],rbx
    inc dword ptr [r15+40]
    mov dword ptr [rbx+36],1
.Lskip:
    add rbx,64
    dec edi
    jnz .Ltry
    cmp [r15+40],esi
    je .Lcycle
    cmp [r15+40],ebp
    jne .Lpass
    xor ebp,ebp
.Lnext:
    mov rbx,[r15+12800+rbp*8]
    mov rsi,[rbx+16]
    mov rdi,[rbx+24]
    mov r8,[rsi+40]
    mov r9,[rdi+40]
    mov r10,[rbx+40]
    mov r11d,[rsi+32]
    mov r12d,[rdi+32]
    mov r13d,[rbx+4]
    .ifdef CORE
    cmp r13d,19
    je .Lmultiple
    cmp r13d,15
    jae .Lbinary
    .endif
    cmp r13d,8
    jae .Lmultiple
.Lbinary:
    mov ecx,r11d
    cmp ecx,-1
    je .LfromRight
    cmp r12d,-1
    je .Llanes
    cmp ecx,r12d
    jne .Lshape
    jmp .Llanes
.LfromRight:
    mov ecx,r12d
.Llanes:
    mov [rbx+32],ecx
    cmp ecx,-1
    jne .Lknown
    mov ecx,1
.Lknown:
    xor r14d,r14d
    test ecx,ecx
    jz .Lvisit
.Llane:
    mov rax,[r8]
    mov rdx,[r9]
    cmp r13d,0
    je .Lplus
    cmp r13d,1
    je .Lminus
    cmp r13d,2
    je .Lmul
    cmp r13d,3
    je .Lless
    cmp r13d,4
    je .Lequal
    cmp r13d,5
    je .Land
    cmp r13d,6
    je .Lor
    .ifdef CORE
    cmp r13d,15
    jae .Lmath
    .endif
    cmp rax,[r15+8]
    ja .Lbounds
    mov rsi,[r15+8]
    sub rsi,rax
    cmp rdx,rsi
    ja .Lbounds
    add rax,[r15]
    cmp rdx,8
    je .Lread8
    cmp rdx,4
    je .Lread4
    cmp rdx,2
    je .Lread2
    cmp rdx,1
    jne .Lshape
    movzx eax,byte ptr [rax]
    jmp .Lsave
.Lread8:
    mov rax,[rax]
    jmp .Lsave
.Lread4:
    mov eax,[rax]
    jmp .Lsave
.Lread2:
    movzx eax,word ptr [rax]
    jmp .Lsave
.Lplus:
    add rax,rdx
    jmp .Lsave
    .ifdef CORE
.Lmath:
    cmp r13d,16
    je .LsignedLess
    cmp r13d,17
    je .Lroot
    test rdx,rdx
    jz .Lbounds
    cmp rdx,-1
    jne .Ldivide
    mov rsi,0x8000000000000000
    cmp rax,rsi
    je .Lbounds
.Ldivide:
    mov rsi,rdx
    cqo
    idiv rsi
    cmp r13d,18
    cmove rax,rdx
    jmp .Lsave
.LsignedLess:
    cmp rax,rdx
    setl al
    movzx eax,al
    jmp .Lsave
.Lroot:
    test rdx,rdx
    jnz .Lshape
    test rax,rax
    js .Lbounds
    mov rdi,rax
    xor eax,eax
    mov esi,0x80000000
.LrootBit:
    or rax,rsi
    mov rdx,rax
    imul rdx,rdx
    cmp rdx,rdi
    jbe .LrootNext
    xor rax,rsi
.LrootNext:
    shr rsi,1
    jnz .LrootBit
    jmp .Lsave
    .endif
.Lminus:
    sub rax,rdx
    jmp .Lsave
.Lmul:
    imul rax,rdx
    jmp .Lsave
.Lless:
    cmp rax,rdx
    setb al
    movzx eax,al
    jmp .Lsave
.Lequal:
    cmp rax,rdx
    sete al
    movzx eax,al
    jmp .Lsave
.Land:
    and rax,rdx
    jmp .Lsave
.Lor:
    or rax,rdx
.Lsave:
    mov [r10+r14*8],rax
    cmp r11d,-1
    je .LholdLeft
    add r8,8
.LholdLeft:
    cmp r12d,-1
    je .LholdRight
    add r9,8
.LholdRight:
    inc r14d
    cmp r14d,ecx
    jb .Llane
    jmp .Lvisit
.Lmultiple:
    cmp r13d,9
    je .Lkeep
    cmp r12d,-1
    jne .Lshape
    cmp qword ptr [r9],0
    jne .Lshape
    cmp r13d,8
    je .Lrange
    cmp r11d,-1
    je .Lshape
    cmp r13d,11
    jbe .Lpairs
    mov dword ptr [rbx+32],-1
    .ifdef CORE
    cmp r13d,19
    je .Lhighest
    .endif
    cmp r13d,14
    je .Lsize
    xor eax,eax
    cmp r13d,12
    sete al
    xor ecx,ecx
.Lfold:
    cmp ecx,r11d
    jae .Lscalar
    mov rdx,[r8+rcx*8]
    cmp rdx,1
    ja .Lshape
    cmp r13d,12
    jne .Lany
    and rax,rdx
    jmp .Lmore
.Lany:
    or rax,rdx
.Lmore:
    inc ecx
    jmp .Lfold
    .ifdef CORE
.Lhighest:
    xor eax,eax
    xor ecx,ecx
.LhighLoop:
    cmp ecx,r11d
    jae .Lscalar
    cmp rax,[r8+rcx*8]
    cmovb rax,[r8+rcx*8]
    inc ecx
    jmp .LhighLoop
    .endif
.Lsize:
    mov eax,r11d
.Lscalar:
    mov [r10],rax
    jmp .Lvisit
.Lrange:
    cmp r11d,-1
    jne .Lshape
    mov rax,[r8]
    cmp rax,256
    ja .Llimit
    mov [rbx+32],eax
    xor ecx,ecx
.Lindices:
    cmp ecx,eax
    jae .Lvisit
    mov [r10+rcx*8],rcx
    inc ecx
    jmp .Lindices
.Lkeep:
    cmp r11d,r12d
    jne .Lshape
    cmp r11d,-1
    je .Lshape
    xor ecx,ecx
    xor edx,edx
.Lfilter:
    cmp ecx,r11d
    jae .LfinishCol
    mov rax,[r9+rcx*8]
    cmp rax,1
    ja .Lshape
    jb .Ladvance
    mov rax,[r8+rcx*8]
    mov [r10+rdx*8],rax
    inc edx
.Ladvance:
    inc ecx
    jmp .Lfilter
.Lpairs:
    xor ecx,ecx
    xor edx,edx
.Louter:
    cmp ecx,r11d
    jae .LfinishCol
    lea esi,[rcx+1]
.Linner:
    cmp esi,r11d
    jae .Lrow
    cmp edx,256
    jae .Llimit
    mov eax,ecx
    cmp r13d,11
    cmove eax,esi
    mov rax,[r8+rax*8]
    mov [r10+rdx*8],rax
    inc edx
    inc esi
    jmp .Linner
.Lrow:
    inc ecx
    jmp .Louter
.LfinishCol:
    mov [rbx+32],edx
.Lvisit:
    .ifdef CORE
    cmp qword ptr [r15+409600+quiet],0
    jne .Lvisited
    .endif
    mov eax,[rbx]
    call .Ltag
    lea rax,[rip+.Lwords]
    mov eax,[rax+r13*4]
    call .Ltag
    mov eax,[rbx+8]
    call .Ltag
    mov eax,[rbx+12]
    call .Ltag
    mov ecx,[rbx+32]
    mov al,86
    cmp ecx,-1
    jne .Ltagged
    mov ecx,1
    mov al,83
.Ltagged:
    out 0xe9,al
    xor edx,edx
.Lprint:
    cmp edx,ecx
    jae .Lendrow
    mov al,32
    out 0xe9,al
    mov rdi,[r10+rdx*8]
    lea rsi,[rip+.Ldigits]
    mov r8d,16
.Lhex:
    rol rdi,4
    mov eax,edi
    and eax,15
    mov al,[rsi+rax]
    out 0xe9,al
    dec r8d
    jnz .Lhex
    inc edx
    jmp .Lprint
.Lendrow:
    mov al,10
    out 0xe9,al
.Lvisited:
    inc ebp
    cmp ebp,[r15+40]
    jb .Lnext
    mov rax,[r15+48]
    cmp dword ptr [rax+32],-1
    jne .Lshape
    mov rax,[rax+40]
    mov rax,[rax]
    cmp rax,1
    ja .Lshape
    jmp .Ldone
.Ltag:
    out 0xe9,al
    shr eax,8
    out 0xe9,al
    shr eax,8
    out 0xe9,al
    shr eax,8
    out 0xe9,al
    mov al,32
    out 0xe9,al
    ret
.Lsyntax:
    mov eax,2
    jmp .Ldone
.Lduplicate:
    mov eax,3
    jmp .Ldone
.Lmissing:
    mov eax,4
    jmp .Ldone
.Lcycle:
    mov eax,5
    jmp .Ldone
.Lbounds:
    mov eax,6
    jmp .Ldone
.Lshape:
    mov eax,7
    jmp .Ldone
.Llimit:
    mov eax,8
.Ldone:
    mov rsp,[r15+16]
    pop r15
    pop r14
    pop r13
    pop r12
    pop rdi
    pop rsi
    pop rbx
    pop rbp
    ret
