.text
.set pitchPx,176
.set pixels,184
.set widthPx,192
.set heightPx,200
.set hidden,208
.set layer,216
.set limit,224
.set brush,232
.set rowNo,240
.set rowCount,248
.set coords,3072
.set page,draft+524
.set memo,draft+544
.Lpicture:
    mov rax,[r14+extent]
    cmp rax,524
    jne .LrejectPicture
    mov eax,[rip+.LdrawPort]
    call .LscalarPort
    jnc .LrejectPicture
    test rax,rax
    jz .LrejectPicture
    mov [r14+layer],rax
    mov qword ptr [r14+limit],64
    mov r12,[r14+pixels]
    mov r13,[r14+widthPx]
    mov rbp,[r14+heightPx]
    mov rdi,r12
    mov rcx,r13
    imul rcx,rbp
    xor eax,eax
    rep stosd
    lea rdi,[r14+page]
    mov ecx,23
    rep stosd
    mov [r14+page],r13d
    mov [r14+page+4],ebp
    mov eax,[r14+hidden]
    mov [r14+page+12],eax
    movzx eax,word ptr [r14+key+2]
    mov [r14+page+16],eax

.LdrawLayer:
    sub qword ptr [r14+limit],1
    jc .LrejectPicture
    mov rax,[r14+layer]
    lea rcx,[r14+draft]
    mov edx,616
    call evaluate
    jnc .LrejectPicture
    mov eax,[rip+.LlayerNext]
    call .LscalarPort
    jnc .LrejectPicture
    mov [r14+layer],rax
    mov eax,[rip+.LlayerIter]
    call .LscalarPort
    jnc .LrejectPicture
    mov [r14+page+8],eax
    mov eax,[rip+.LlayerKind]
    call .LscalarPort
    jnc .LrejectPicture
    cmp rax,2
    ja .LrejectPicture
    mov [r14+brush],rax
    xor ebx,ebx
    test eax,eax
    jnz .LcolumnsIn
    # Nine scalar results feed every following layer.
    lea rsi,[rip+.Lsets]
.LstoreMemo:
    mov eax,[rsi+rbx*4]
    call .LscalarPort
    jnc .LrejectPicture
    mov [r14+memo+rbx*8],rax
    inc ebx
    cmp ebx,9
    jb .LstoreMemo
    cmp qword ptr [r14+memo+64],1
    ja .LrejectPicture
    jmp .LlayerDone

.LcolumnsIn:
    lea rsi,[rip+.LdrawFields]
    mov qword ptr [r14+rowCount],-1
.LbindDraw:
    mov eax,[rsi+rbx*4]
    call .Lfind
    jnc .LrejectPicture
    mov ecx,[rdx+32]
    mov rax,[rdx+40]
    mov [r14+coords+rbx*8],rax
    cmp ecx,-1
    je .Lfixed
    cmp ecx,256
    ja .LrejectPicture
    cmp qword ptr [r14+rowCount],-1
    je .LfirstCount
    cmp [r14+rowCount],rcx
    jne .LrejectPicture
.LfirstCount:
    mov [r14+rowCount],rcx
    mov qword ptr [r14+coords+40+rbx*8],8
    jmp .LmoreFields
.Lfixed:
    mov qword ptr [r14+coords+40+rbx*8],0
.LmoreFields:
    inc ebx
    cmp ebx,5
    jb .LbindDraw
    mov rbx,[r14+rowCount]
    cmp rbx,-1
    jne .LhaveCount
    mov ebx,1
.LhaveCount:
    test ebx,ebx
    jz .LlayerDone
.LrunPaint:
    .irp f,0,1,2,3,4
        mov rax,[r14+coords+8*\f]
        mov rdx,[rax]
        mov [r14+coords+80+8*\f],rdx
        add rax,[r14+coords+40+8*\f]
        mov [r14+coords+8*\f],rax
    .endr
    mov rdi,[r14+coords+80]
    mov rsi,[r14+coords+88]
    mov rdx,[r14+coords+96]
    mov rcx,[r14+coords+104]
    mov eax,[r14+coords+112]
    and eax,0xffffff
    cmp qword ptr [r14+brush],1
    jne .Lstroke
    call .LpaintBox
    jmp .Lpainted
.Lstroke:
    call .LpaintLine
.Lpainted:
    dec ebx
    jnz .LrunPaint
.LlayerDone:
    cmp qword ptr [r14+layer],0
    jne .LdrawLayer
    cmp qword ptr [r14+memo+64],0
    je .LshowPage
    call .Lhud
.LshowPage:
    mov eax,[r14+memo+64]
    xor eax,1
    mov [r14+hidden],rax
    stc
    ret
.LrejectPicture:
    clc
    ret
.LdrawPort:   .ascii "draw"
.LlayerKind:  .ascii "kind"
.LlayerIter:  .ascii "iter"
.LlayerNext:  .ascii "next"
.Lsets:       .ascii "setAsetBsetCsetDsetEsetFsetGsetHsetI"
.LdrawFields: .ascii "xOneyOnexTwoyTwotint"
