.text
.set io,221184
.LscanName: .ascii "scan"
read_input:
    mov eax,23
    lea rcx,[r14+io]
    mov edx,128
    call evaluate
    jnc 1f
    lea rsi,[rip+.LinputRoles]
    lea rdi,[rip+.LinputOps]
    jmp check_suppliers
1:  ret

# The route copy is at 3584. No live firmware pointer comes across.
start_input:
    lea r13,[r14+io]
    lea rdi,[r13+64]
    xor eax,eax
    mov ecx,440
    rep stosq
    cmp qword ptr [r14+192],1
    jne .LclosedKey
    cmp qword ptr [r14+1664],1
    jne .LclosedKey
    call read_input
    jnc .LclosedKey
    mov rax,[r13+48]
    mov [r13+184],rax
    mov qword ptr [r13+128],9
.LclosedKey:
    ret

# Discard boot bytes and wait for two quiet samples before accepting a make.
sample_input:
    lea r13,[r14+io]
    mov qword ptr [r13+200],0
    mov rax,[r13+184]
    test rax,rax
    jz .Lsilent
    cmp rax,[r13+56]
    jne .LbadKey
    cmp rax,[r13+48]
    jne .LbadKey
    in al,0x64
    mov [r13+208],al
    test al,0xc0
    jnz .LerrorKey
    test al,1
    jz .LemptyKey
    test al,0x20
    jnz .LauxKey
    in al,0x60
    movzx eax,al
    mov qword ptr [r13+144],0
    inc qword ptr [r13+136]
    mov rdx,[r13+136]
    and edx,31
    shl edx,5
    lea rdi,[r13+512+rdx]
    mov [rdi],rax
    mov rcx,[r14+128]
    mov [rdi+8],rcx
    mov rdx,[r13+128]
    mov [rdi+16],rdx
    mov rdx,[r13+184]
    mov [rdi+24],rdx
    test al,al
    jz .LerrorKey
    cmp al,255
    je .LerrorKey
    cmp qword ptr [r13+128],9
    je .Ldiscard
    cmp qword ptr [r13+128],5
    je .Ldiscard
    mov rdx,[r13+64]
    cmp rdx,3
    jae .LrejectKey
    test rdx,rdx
    jnz .Lappend
    mov [r13+96],rcx
    mov r8,[r13+184]
    mov [r13+112],r8
    mov qword ptr [r13+80],0
    mov qword ptr [r13+88],0
.Lappend:
    mov [r13+72+rdx*8],rax
    inc qword ptr [r13+64]
    mov [r13+104],rcx
    mov qword ptr [r13+128],2
    call read_input
    jnc .LbadKey
    mov eax,[rip+.LscanName]
    call .LscalarPort
    jnc .LbadKey
    test rax,rax
    jnz .LofferKey
    cmp qword ptr [r13+64],3
    jae .LrejectKey
    jmp .Lsilent
.Ldiscard:
    inc qword ptr [r13+152]
    cmp qword ptr [r13+152],16
    ja .LerrorKey
    jmp .Lsilent
.LemptyKey:
    cmp qword ptr [r13+128],2
    jne .Lquiet
    mov rax,[r14+128]
    sub rax,[r13+96]
    cmp rax,16
    ja .LrejectKey
    jmp .Lsilent
.Lquiet:
    cmp qword ptr [r13+144],2
    jae .Lsilent
    inc qword ptr [r13+144]
    cmp qword ptr [r13+144],2
    jb .Lsilent
    mov qword ptr [r13+152],0
    mov rax,[r13+120]
    test rax,rax
    jz 1f
    inc rax
1:  inc rax
    mov [r13+128],rax
    jmp .Lsilent
.LofferKey:
    cmp eax,17
    jne .LbadKey
    mov rdx,[r13+64]
    dec rdx
    cmp rdx,2
    ja .LbadKey
    test rdx,rdx
    jz .LbadKey
    mov [r13+120],rdx
    mov [r13+160],rax
    mov rdx,[r13+136]
    mov [r13+200],rdx
    mov qword ptr [r13+128],5
    mov qword ptr [r13+64],0
    ret
.LrejectKey:
    mov qword ptr [r13+128],5
    mov qword ptr [r13+64],0
    mov qword ptr [r13+144],0
    inc qword ptr [r13+168]
    jmp .Lsilent
.LauxKey:
    mov eax,6
    jmp .LoffKey
.LerrorKey:
    mov eax,7
    jmp .LoffKey
.LbadKey:
    mov eax,8
.LoffKey:
    mov [r13+128],rax
    mov qword ptr [r13+184],0
    mov qword ptr [r13+64],0
.Lsilent:
    xor eax,eax
    ret

claim_scan:
    lea r13,[r14+io]
    xor edx,edx
    xchg [r13+200],rdx
    test rdx,rdx
    jz .Lsilent
    cmp rdx,[r13+136]
    jne .Lsilent
    cmp rax,[r13+160]
    jne .Lsilent
    mov rdx,[r13+184]
    test rdx,rdx
    jz .Lsilent
    cmp rdx,[r13+112]
    jne .Lsilent
    cmp rdx,[r13+56]
    jne .Lsilent
    mov rdx,[r14+128]
    cmp rdx,[r13+104]
    jne .Lsilent
    sub rdx,[r13+96]
    cmp rdx,16
    ja .Lsilent
    ret

record_action:
    lea r13,[r14+io]
    lea rdi,[r13+224]
    mov eax,1
    stosq
    .irp n,160,136,104
        mov rax,[r13+\n]
        stosq
    .endr
    mov rax,[r14+1760]
    stosq
    mov rax,[r14+1664]
    stosq
    mov rax,[r13+112]
    stosq
    mov rax,[r13+120]
    stosq
    lea rsi,[r13+224]
    mov rax,[r14+1664]
    and eax,15
    shl eax,6
    lea rdi,[r13+2560+rax]
    mov ecx,8
    rep movsq
    ret

.LinputRoles:
    .ascii "flag00000008fail00080008path00160008many00240008"
    .ascii "vend00320002kind00340002hops00400008seen00480008"
    .ascii "here00560008archflag0002portarch0002okayfail0000"
    .ascii "goodpath0000onlymany0001eisa84248424makevendeisa"
    .ascii "oldKkind0769newKkind0771keysoldKnewKtermmakekeys"
    .ascii "root0000hopsnearhops0017linerootnearnodetermline"
    .ascii "born0000seensamehereseenlivebornsamefullsize0128"
    .ascii "haveportokaypickgoodonlyfrompicknodebothhavefrom"
    .ascii "oncelivefullbackbothonce"
    .ascii "numb00640008lead00720008next00800008last00880008"
    .ascii "then00960008time01040008unit01120008mode01200008"
    .ascii "heldunitherespantimethensoonspan0017tick0000then"
    .ascii "agedsoonticksafeheldagedfrshbacksafepairnumb0002"
    .ascii "tripnumb0003downlead0017hitBlead0029upAAnext0145"
    .ascii "upBAnext0240upBBlast0029endAdownupAAendBupBAupBB"
    .ascii "allBhitBendBfitsmode0002diffmode0001anyBdiff0000"
    .ascii "setAfitspairsetBanyBtriptapAsetAendAtapBsetBallB"
    .ascii "ruletapAtapBsendrulefrshscansend0017"
    .long 0
.LinputOps:
    .byte 7,7,7,7, 7,7,7,7, 7,5,4,4, 4,4,0,4
    .byte 4,4,6,5, 3,3,5,5, 3,4,5,4, 5,5,5,5, 5,5
    .fill 8,1,7
    .byte 4,1,3,3, 5,5,5,4, 4,4,4,4, 4,4,5,5
    .byte 5,3,4,4, 5,5,5,5, 6,5,2
.if (.LinputOps-.LinputRoles-4) != (.-.LinputOps)*12
.error "Input role and operation counts differ"
.endif
