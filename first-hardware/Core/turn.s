.text
# The accepted page sits in Core's retired table reserve, outside all six offers.
.set accepted,212992
# RAX holds one permitted scan or zero. Service only a delivered tick.
turn:
    cld
    mov qword ptr [r14+1896],0
    test rax,rax
    jz 1f
    call claim_scan
1:  cmp rax,255
    ja .LturnStop
    mov rdx,cr3
    cmp rdx,[r14+56]
    jne .LturnStop
    cmp qword ptr [r14+40],0
    jne .LturnStop
    cmp qword ptr [r14+1824],0
    jne .LturnStop
    mov rdx,[r14+128]
    cmp [r12],rdx
    ja .LturnStop
    je .LturnIdle
    inc qword ptr [r12]
    cmp qword ptr [r12],1
    jne .LscanReady
    xor eax,eax
.LscanReady:
    mov [r12+4088],rax
    mov [r14+1648],rax
    mov qword ptr [r12+8],0
    mov rax,[r12]
    mov [r14+1760],rax
    mov rax,[r14+160]
    cmp rax,3
    jne .LturnStop
    mov [r14+1752],rax
    mov rcx,r12
    mov edx,4096
    call evaluate
    jnc .LturnStop
    lea rsi,[rip+.LturnFields]
    xor ebp,ebp
.LturnRead:
    mov eax,[rsi+rbp*4]
    call .LscalarPort
    jnc .LturnStop
    mov [r14+1024+rbp*8],rax
    inc ebp
    cmp ebp,9
    jb .LturnRead
    mov qword ptr [r14+1896],1
    lea r13,[r14+1024]
    cmp qword ptr [r13+56],3
    jne .LturnStop
    # The page ledger follows elapsed ticks, including ticks without a picture.
    mov rax,[r13+8]
    or rax,[r13+16]
    or rax,[r13+24]
    cmp rax,1
    ja .LturnStop
    mov rax,[r12+56]
    add rax,[r13+24]
    jc .LturnStop
    cmp rax,[r13+32]
    jne .LturnStop
    mov rbx,[r12+16]
    mov r9,[r13]
    cmp r9,[r12+32]
    ja .LturnStop
    cmp rbx,[r12+32]
    ja .LturnStop
    mov rax,rbx
    shl rax,12
    add rax,[r12+40]
    cmp rax,[r13+40]
    jne .LturnStop
    mov rax,r9
    shl rax,12
    add rax,[r12+40]
    cmp rax,[r13+48]
    jne .LturnStop
    cmp r9,rbx
    je .LloanDone
    cmp qword ptr [r13+24],1
    jne .LturnStop
    mov rdi,[r14+224]
    cmp r9,rbx
    jb .LgiveBack
    inc rbx
    cmp r9,rbx
    jne .LturnStop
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
    jmp .LloanDone
.LgiveBack:
    inc r9
    cmp r9,rbx
    jne .LturnStop
    lea rdi,[rdi+rbx*8]
    shl rbx,12
    lea r8,[r12+rbx]
    mov rax,[r8+16]
    cmp rax,[r13+48]
    jne .LturnStop
    mov rax,[r8+24]
    cmp rax,[r13+40]
    jne .LturnStop
    call detach
.LloanDone:
    mov rax,[r13]
    mov [r12+16],rax
    mov rax,[r13+8]
    mov [r12+24],rax
    mov rax,[r13+16]
    mov [r12+48],rax
    mov rax,[r13+32]
    mov [r12+56],rax
    cmp qword ptr [r13+24],0
    je .LloanLogged
    and eax,63
    imul eax,eax,48
    lea rdi,[r12+64+rax]
    .irp field,56,0,8
        mov rax,[r12+\field]
        stosq
    .endr
    mov rax,[r13+40]
    stosq
    mov rax,[r13+48]
    stosq
    mov rax,[r12+24]
    stosq
.LloanLogged:
    mov rax,[r13+64]
    cmp qword ptr [r14+1664],0
    jne .LlaterTurn
    cmp rax,4
    jne .LturnStop
    cmp qword ptr [r12],1
    jne .LturnStop
    jmp .LdoTurn
.LlaterTurn:
    test rax,rax
    jz .LturnIdle
    cmp rax,5
    jne .LturnStop
    cmp qword ptr [r14+1648],0
    je .LturnStop
.LdoTurn:
    lea rcx,[r14+1536]
    mov edx,128
    call evaluate
    jnc .LturnStop
    get gate
    cmp rax,6
    jne .LturnStop
    mov [r14+1880],rax
    get make
    cmp qword ptr [r14+1088],4
    jne .LinputTurn
    cmp rax,1
    jne .LturnStop
    get base
    cmp [r14+1952],rax
    jne .LturnStop
    mov [r14+1616],rax
    get span
    cmp [r14+1960],rax
    jne .LturnStop
    mov [r14+1624],rax
    get vpag
    cmp [r14+1968],rax
    jne .LturnStop
    mov [r14+1680],rax
    get next
    cmp rax,17
    jne .LturnStop
    mov [r14+1688],rax
    call prepare_world
    xor eax,eax
    jmp .LadmitTurn
.LinputTurn:
    test rax,rax
    jnz .LturnStop
    get char
    test rax,rax
    jz .LturnIdle
    cmp rax,127
    ja .LturnStop
    mov rdx,[r14+accepted+active]
    cmp rdx,18
    jne .LturnStop
    mov [r14+1688],rdx
.LadmitTurn:
    mov [r14+1832],rax
    mov qword ptr [r14+1896],2
    call pack_world
    call authorize
    cmp eax,1
    jne .LturnDeclined
    mov rdx,[r14+1080]
    mov [r14+160],rdx
    ret
.LturnDeclined:
    cmp qword ptr [r14+1664],0
    je .LturnStop
.LturnIdle:
    xor eax,eax
    ret
.LturnStop:
    mov eax,2
    ret
.LturnFields: .ascii "liveholdmodeemitmarkfromintonextwork"

prepare_world:
    mov r8,[r14+1616]
    test r8d,4095
    jnz .Lafter
    cmp r8,0x100000
    jb .Lafter
    mov r9,[r14+1624]
    cmp r9,2
    jb .Lafter
    cmp r9,2251
    ja .Lafter
    call validate_span
    jnc .Lafter
    cmp r9,[r14+136]
    ja .Lafter
    call panel_ready
    mov r8,worldBase
    mov r9,[r14+1624]
    mov r10,[r14+1616]
    bts r10,63
    or r10,3
.LworldMap:
    call leaf
    cmp qword ptr [rdi],0
    jne .Lafter
    mov [rdi],r10
    invlpg [r8]
    add r8,4096
    add r10,4096
    dec r9
    jnz .LworldMap
    mov rdi,worldBase
    mov rcx,[r14+1624]
    shl rcx,9
    xor eax,eax
    rep stosq
    lea rdi,[r14+accepted]
    mov ecx,512
    rep stosq
    ret

# Only the supervisor mapping can receive the published rows.
panel_ready:
    cmp qword ptr [r14+1608],0
    je .Lafter
    cmp qword ptr [r14+1584],1
    jne .Lafter
    mov rax,[r14+1544]
    mov rdx,[r14+1552]
    cmp rax,800
    jb .Lafter
    cmp rax,1920
    ja .Lafter
    cmp rdx,600
    jb .Lafter
    cmp rdx,1200
    ja .Lafter
    cmp rax,[r14+1560]
    ja .Lafter
    imul rax,rdx
    add rax,1023
    shr rax,10
    inc rax
    cmp [r14+1624],rax
    jne .Lafter
    mov rax,[r14+1560]
    mul rdx
    test rdx,rdx
    jnz .Lafter
    cmp rax,2304*1024
    ja .Lafter
    shl rax,2
    cmp rax,[r14+1576]
    ja .Lafter
    add rax,4095
    shr rax,12
    cmp rax,[r14+1680]
    jne .Lafter
    mov r9,rax
    mov r10,[r14+1536]
    test r10,r10
    jz .Lafter
    test r10d,4095
    jnz .Lafter
    bts r10,63
    or r10,27
    mov r8,videoBase
.LpanelPage:
    call leaf
    mov rax,[rdi]
    and rax,-97
    cmp rax,r10
    jne .Lafter
    add r8,4096
    add r10,4096
    dec r9
    jnz .LpanelPage
    ret

# Rebuild all user-visible fields from the last committed snapshot.
restore_world:
    lea rsi,[r14+accepted]
    mov rdi,worldBase
    mov ecx,512
    rep movsq
    mov rdi,worldBase
    lea rax,[rdi+4096]
    mov [rdi+pixels],rax
    mov rax,[r14+1544]
    mov [rdi+widthPx],rax
    mov rax,[r14+1552]
    mov [rdi+heightPx],rax
    mov rax,[r14+1560]
    mov [rdi+pitchPx],rax
    ret

state_ok:
    mov rsi,worldBase
    lea rax,[rsi+4096]
    cmp [rsi+pixels],rax
    jne .LstateBad
    mov rax,[r14+1544]
    cmp [rsi+widthPx],rax
    jne .LstateBad
    mov rax,[r14+1552]
    cmp [rsi+heightPx],rax
    jne .LstateBad
    mov rax,[r14+1560]
    cmp [rsi+pitchPx],rax
    jne .LstateBad
    cmp qword ptr [rsi+active],18
    jne .LstateBad
    cmp qword ptr [rsi+follow],18
    jne .LstateBad
    cmp qword ptr [rsi+current],18
    jne .LstateBad
    cmp qword ptr [rsi+pauseForKey],1
    jne .LstateBad
    cmp qword ptr [rsi+used],524
    jne .LstateBad
    cmp qword ptr [rsi+extent],524
    jne .LstateBad
    cmp qword ptr [rsi+hidden],1
    ja .LstateBad
    mov rax,[r14+1664]
    cmp [rsi+seen],rax
    jne .LstateBad
    test rax,rax
    jz .LcheckLive
    mov rax,[r14+accepted+live]
    cmp [rsi+live],rax
    jne .LstateBad
.LcheckLive:
    lea rdi,[rsi+draft]
    add rsi,live
    mov ecx,524
    repe cmpsb
    jne .LstateBad
    stc
    ret
.LstateBad:
    clc
    ret

save_world:
    mov rsi,worldBase
    lea rdi,[r14+accepted]
    .irp field,active,used,seen,hidden
        mov rax,[rsi+\field]
        mov [rdi+\field],rax
    .endr
    add rsi,live
    add rdi,live
    mov ecx,524
    rep movsb
    ret

publish_rows:
    mov rdi,videoBase
    mov rsi,worldBase+4096
    mov r8,[r14+1560]
    sub r8,[r14+1544]
    shl r8,2
    mov r9,[r14+1552]
.Lpublish:
    mov rcx,[r14+1544]
    rep movsd
    add rdi,r8
    dec r9
    jnz .Lpublish
    sfence
    ret
