.text
.set active,24
.set used,32
.set seen,40
.set laps,48
.set current,56
.set extent,64
.set key,80
.set follow,96
.set pauseForKey,104
.set retained,112
.set newSize,120
.set viewAt,128
.set offsets,136
.set widths,144
.set values,152
.set count,160
.set live,1024
.set draft,2048
.set capacity,1024
.Lturn:
    lea rsi,[r14+live]
    lea rdi,[r14+draft]
    mov rcx,[r14+used]
    rep movsb
    mov rax,[r14+seen]
    stosq
    inc qword ptr [r14+seen]
    mov eax,[r14+key]
    stosd
    mov rax,[r14+used]
    add rax,12
    mov [r14+extent],rax
    mov rax,[r14+active]
    mov [r14+current],rax

.LstartTurn:
    mov qword ptr [r14+laps],16
.Lfollow:
    sub qword ptr [r14+laps],1
    jc .Lrefuse
    mov rax,[r14+current]
    lea rcx,[r14+draft]
    mov rdx,[r14+extent]
    call evaluate
    jnc .Lrefuse
    call .Lplan
    jnc .Lrefuse

    # Nothing outside the draft changes between two waits.
    mov rcx,[r14+newSize]
    mov rax,[r14+retained]
    sub rcx,rax
    lea rdi,[r14+rax+draft]
    xor eax,eax
    rep stosb
    mov rsi,[r14+offsets]
    mov rbx,[r14+widths]
    mov rdx,[r14+values]
    xor ebp,ebp
.Lapply:
    mov rax,[rsi+rbp*8]
    lea rdi,[r14+rax+draft]
    mov rcx,[rbx+rbp*8]
    mov rax,[rdx+rbp*8]
.Lbyte:
    stosb
    shr rax,8
    loop .Lbyte
    inc ebp
    cmp rbp,[r14+count]
    jb .Lapply
    mov rax,[r14+newSize]
    mov [r14+extent],rax
    mov rax,[r14+follow]
    mov [r14+current],rax
    test rax,rax
    jz .Lcommit
    cmp qword ptr [r14+pauseForKey],0
    je .Lfollow
.Lcommit:
    call .Lpicture
    jnc .Lrefuse
    mov rax,[r14+follow]
    mov [r14+active],rax
    mov rcx,[r14+extent]
    mov [r14+used],rcx
    lea rsi,[r14+draft]
    lea rdi,[r14+live]
    rep movsb
    mov rcx,capacity
    sub rcx,[r14+used]
    xor eax,eax
    rep stosb
    jmp .Lfinished
.Lplan:
    lea rsi,[rip+.Lports]
    xor ebp,ebp
.Lport:
    mov eax,[rsi+rbp*4]
    call .Lfind
    jnc .LnoPlan
    mov ecx,[rdx+32]
    mov rax,[rdx+40]
    cmp ebp,5
    jae .Lvector
    cmp ecx,-1
    jne .LnoPlan
    mov rax,[rax]
    jmp .LstorePort
.Lvector:
    cmp ecx,-1
    jne .LwidthKnown
    mov ecx,1
.LwidthKnown:
    test ecx,ecx
    jz .LnoPlan
    cmp ebp,5
    jne .LcheckWidth
    mov [r14+count],rcx
.LcheckWidth:
    cmp [r14+count],rcx
    jne .LnoPlan
.LstorePort:
    mov [r14+rbp*8+follow],rax
    inc ebp
    cmp ebp,8
    jb .Lport
    mov rax,[r14+follow]
    cmp rax,31
    ja .LnoPlan
    test rax,rax
    jz .LcheckSpan
    shl eax,4
    cmp qword ptr [r15+rax+409600+sections],0
    je .LnoPlan
.LcheckSpan:
    cmp qword ptr [r14+pauseForKey],1
    ja .LnoPlan
    mov rax,[r14+retained]
    cmp rax,[r14+extent]
    ja .LnoPlan
    mov rdi,[r14+newSize]
    cmp rax,rdi
    ja .LnoPlan
    cmp rdi,capacity-12
    ja .LnoPlan
    mov rcx,[r14+viewAt]
    add rcx,4
    jc .LnoPlan
    cmp rcx,rdi
    ja .LnoPlan
    mov rsi,[r14+offsets]
    mov rbx,[r14+widths]
    xor ebp,ebp
    xor eax,eax
.LcheckRow:
    cmp [rsi+rbp*8],rax
    jb .LnoPlan
    mov rax,[rsi+rbp*8]
    mov rcx,[rbx+rbp*8]
    test rcx,rcx
    jz .LnoPlan
    cmp rcx,8
    ja .LnoPlan
    add rax,rcx
    jc .LnoPlan
    cmp rax,rdi
    ja .LnoPlan
    inc ebp
    cmp rbp,[r14+count]
    jb .LcheckRow
    stc
    ret
.LnoPlan:
    clc
    ret

.Lports: .ascii "nextwaittakeroomviewdestwidegive"
