.text
# Six offers at intake+64, checked addresses, spans and masks at intake+256.
pack_world:
    lea rdi,[r14+intake]
    mov ecx,512
    xor eax,eax
    rep stosq
    # The index will be rebuilt from a supervisor list on every visit.
    .irp id,7,8,9,11,12,17,18,19,20,21,22,31
        cmp qword ptr [r14+sections+16*\id+8],0
        setne byte ptr [r14+intake+208+\id]
    .endr

    lea rax,[rip+supervisor]
    sub rax,[r14+72]
    jc .Lafter
    test rax,4095
    jnz .Lafter
    shr rax,12
    jz .Lafter
    cmp rax,[r14+80]
    jae .Lafter
    mov [r14+1800],rax
    lea rdi,[r14+intake+64]
    mov eax,1
    stosq
    mov rax,[r14+72]
    stosq
    mov rax,[r14+1800]
    stosq
    mov eax,2
    stosq
    lea rax,[r14+userBook]
    stosq
    mov eax,16
    stosq
    mov eax,3
    stosq
    lea rax,[r14+userSpace]
    stosq
    mov eax,101
    stosq
    mov eax,4
    stosq
    lea rax,[r14+userStack]
    stosq
    mov eax,4
    stosq
    mov eax,5
    stosq
    mov rax,worldBase
    stosq
    mov eax,1
    stosq
    mov eax,6
    stosq
    mov rax,worldBase+4096
    stosq
    mov rax,[r14+1624]
    dec rax
    stosq
    ret

.macro answer key
    mov eax,[rip+.Lport_\key]
    call .LscalarPort
    jnc .Lclosed
.endm
.irp which,wait,next,show,base,span,mask,lend
.Lport_\which: .ascii "\which"
.endr
authorize:
    lea rdi,[r14+intake]
    .irp src,1544,1552,1760,1088,1664,1832
        mov rax,[r14+\src]
        stosq
    .endr
    mov rax,[r14+1880]
    cmp rax,6
    jne .Lclosed
    lea rcx,[r14+intake]
    mov edx,240
    call evaluate
    jnc .Lclosed
    answer wait
    test rax,rax
    jz .Lclosed
    cmp rax,512
    ja .Lclosed
    mov [r14+1816],rax
    answer next
    cmp rax,10
    jne .Lclosed
    mov [r14+1888],rax
    lea rdi,[r14+intake+256]
    .irp name,base,span,mask
        mov eax,[rip+.Lport_\name]
        call .Lfind
        jnc .Lclosed
        cmp dword ptr [rdx+32],6
        jne .Lclosed
        mov rsi,[rdx+40]
        mov ecx,6
        rep movsq
    .endr

    # Each grant must cover the full offer so the same pages can be revoked.
    lea rsi,[r14+intake+64]
    lea rdi,[r14+intake+256]
    xor ebx,ebx
.LcheckGrant:
    mov rax,[rdi+rbx*8]
    cmp rax,[rsi+8]
    jne .Lclosed
    mov rax,[rdi+rbx*8+48]
    test rax,rax
    jz .Lclosed
    cmp rax,[rsi+16]
    jne .Lclosed
    mov rax,[rdi+rbx*8+96]
    test ebx,ebx
    jz .LreadGrant
    btr rax,63
    jnc .Lclosed
    cmp ebx,1
    je .LreadGrant
    cmp rax,7
    jne .Lclosed
    jmp .Lchecked
.LreadGrant:
    cmp rax,5
    jne .Lclosed
.Lchecked:
    add rsi,24
    inc ebx
    cmp ebx,6
    jb .LcheckGrant
    mov rax,[rdi+136]
    and eax,7
    mov [r14+1808],rax
    # A page with old sections must never travel with a smaller grant.
    mov eax,[rip+.Lport_lend]
    call .Lfind
    jnc .Lclosed
    mov ebp,[rdx+32]
    test ebp,ebp
    jz .Lclosed
    cmp ebp,31
    ja .Lclosed
    mov rbx,[rdx+40]
    xor r10d,r10d
    xor ecx,ecx
    xor edx,edx
.LcheckList:
    mov rax,[rbx+rcx*8]
    cmp rax,rdx
    jbe .Lclosed
    cmp rax,31
    ja .Lclosed
    cmp byte ptr [r14+rax+intake+208],1
    jne .Lclosed
    mov edx,eax
    shl eax,4
    mov r8,[r14+rax+sections]
    cmp r8,[r14+book]
    jb .Lclosed
    mov r9,[r14+rax+sections+8]
    add r8,r9
    jc .Lclosed
    cmp r8,[r14+bookEnd]
    ja .Lclosed
    add r10,r9
    jc .Lclosed
    cmp r10,65536
    ja .Lclosed
    inc ecx
    cmp ecx,ebp
    jb .LcheckList
    mov qword ptr [r14+1896],3
    # A failed turn leaves no reader state or stack for its successor.
    lea rdi,[r14+userSpace]
    xor eax,eax
    mov ecx,101*512
    rep stosq
    lea rdi,[r14+userStack]
    mov ecx,4*512
    rep stosq
    lea r8,[r14+userBook]
    mov r9d,16
.Lunseal:
    call leaf
    mov rax,[rdi]
    and rax,-97
    btr rax,63
    jnc .Lafter
    dec rax
    cmp rax,r8
    jne .Lafter
    or byte ptr [rdi],2
    invlpg [r8]
    add r8,4096
    dec r9d
    jnz .Lunseal
    lea rdi,[r14+userBook]
    xor eax,eax
    mov ecx,16*512
    rep stosq
    lea r8,[r14+userSpace+409600]
    lea rdi,[r8+sections]
    mov ecx,64
    rep stosq
    mov qword ptr [r8+quiet],1
    lea rdi,[r14+userBook]
    xor edx,edx
.LcopySection:
    mov rax,[rbx]
    shl eax,4
    mov rsi,[r14+rax+sections]
    mov rcx,[r14+rax+sections+8]
    mov [r8+rax+sections],rdi
    mov [r8+rax+sections+8],rcx
    rep movsb
    add rbx,8
    dec ebp
    jnz .LcopySection
    lea r8,[r14+userBook]
    mov r9d,16
.Lseal:
    call leaf
    and byte ptr [rdi],0xfd
    invlpg [r8]
    add r8,4096
    dec r9d
    jnz .Lseal
    call restore_world
    mov rdi,worldBase
    mov rax,[r14+1688]
    mov [rdi+current],rax
    mov rax,[r14+1832]
    mov [rdi+key+2],ax
    lea rdi,[r14+userSpace+409600]
    mov rax,[r14+1760]
    mov [rdi+1760],rax
    mov rax,[r14+1752]
    mov [rdi+1752],rax
    mov [r14+1776],rsp
    mov rax,[r14+128]
    mov [r14+1848],rax
    mov qword ptr [r14+1912],0
    mov qword ptr [r14+1920],0
    mov qword ptr [r14+1824],1
    call change_pages
    mov qword ptr [r14+1896],4

    # The world starts with empty x87 and XMM registers.
    mov word ptr [r14+intake+2048],0x037f
    mov dword ptr [r14+intake+2048+24],0x1f80
    fxrstor64 [r14+intake+2048]
    # IF is set, IOPL is zero.
    push 0x23
    lea rax,[r14+userTop]
    push rax
    push 0x202
    push 0x1b
    lea rax,[rip+world_entry]
    push rax
    mov ax,0x23
    mov ds,ax
    mov es,ax
    .irp reg,ebx,ecx,edx,edi,esi,ebp,r8d,r9d,r10d,r11d,r12d,r13d
        xor \reg,\reg
    .endr
    mov rax,[r14+1832]
    lea r15,[r14+userSpace]
    mov r14,worldBase
    iretq

# Check the exact backing frame on grant and again on withdrawal.
change_pages:
    lea rsi,[r14+intake+256]
    xor ebx,ebx
.LgrantRange:
    mov r8,[rsi+rbx*8]
    mov r9,[rsi+rbx*8+48]
    mov r10,[rsi+rbx*8+96]
    mov r11,r8
    cmp ebx,4
    jb .LsetPage
    mov rdx,worldBase
    sub r11,rdx
    add r11,[r14+1616]
.LsetPage:
    call leaf
    mov rax,[rdi]
    and rax,-97
    mov rdx,r11
    or rdx,r10
    cmp qword ptr [r14+1824],0
    je .LrevokePage
    xor rdx,4
    cmp rax,rdx
    jne .Lafter
    or rdx,4
    inc qword ptr [r14+1920]
    jmp .LchangePage
.LrevokePage:
    cmp rax,rdx
    jne .Lafter
    xor rdx,4
    inc qword ptr [r14+1912]
.LchangePage:
    mov [rdi],rdx
    invlpg [r8]
    cmp [rdi],rdx
    jne .Lafter
    cmp qword ptr [r14+1824],0
    jne .Lchanged
    test byte ptr [rdi],4
    jz .Lchanged
    inc qword ptr [r14+result+40]
.Lchanged:
    add r11,4096
    add r8,4096
    dec r9
    jnz .LsetPage
    inc ebx
    cmp ebx,6
    jb .LgrantRange
    ret

# An interrupted reader can have anything in R14. The GDT is ours.
find_core:
    sub rsp,16
    sgdt [rsp]
    mov r14,[rsp+2]
    sub r14,4096
    add rsp,16
    ret

.LreturnGate:
    mov ecx,128
    xor r8d,r8d
    xor r9d,r9d
    jmp .LbackInCore
.Lexpired:
    add rsp,16
    mov ecx,64
    xor r8d,r8d
    xor r9d,r9d
    jmp .LcutShort
.LpageFault:
    mov ecx,14
    mov r9,cr2
    pop r8
    jmp .LcutShort
.Lprotection:
    mov ecx,13
    xor r9d,r9d
    pop r8
.LcutShort:
    xor eax,eax
    xor edx,edx
.LbackInCore:
    # The interrupt frame holds a user stack pointer. Use the saved Core stack instead.
    cld
    cmp word ptr [rsp+8],0x1b
    jne .LclockFault
    call find_core
    cmp qword ptr [r14+1824],1
    jne .LclockFault
    mov [r14+result],rax
    mov [r14+result+8],rcx
    mov rax,[rsp+8]
    and eax,3
    mov [r14+result+16],rax
    mov rax,[r14+128]
    sub rax,[r14+1848]
    mov [r14+result+24],rax
    mov rax,[r14+1816]
    mov [r14+result+32],rax
    mov rax,[r14+1760]
    mov [r14+result+48],rax
    mov [r14+result+56],rdx
    mov [r14+result+64],r8
    mov [r14+result+72],r9
    mov rax,[rsp]
    mov [r14+result+80],rax
    mov [r14+result+88],rsp
    mov rax,[rsp+24]
    mov [r14+result+104],rax
    mov rax,[rsp+32]
    mov [r14+result+112],rax
    mov rax,[rsp+16]
    mov [r14+result+120],rax
    mov ax,16
    mov ss,ax
    mov ds,ax
    mov es,ax
    xor eax,eax
    mov fs,ax
    mov gs,ax
    mov rsp,[r14+1776]
    lea r15,[r14-409600]
    mov r12,window
    mov qword ptr [r14+result+40],0
    mov qword ptr [r14+1824],0
    call change_pages
    inc qword ptr [r14+1792]
    cmp qword ptr [r14+result+40],0
    jne .Lafter
    mov rax,[r14+1912]
    test rax,rax
    jz .Lafter
    cmp rax,[r14+1920]
    jne .Lafter
    mov qword ptr [r14+1896],5
    call check_return
    jnc .Lclosed
    call panel_ready
    mov qword ptr [r14+1896],6
    call publish_rows
    call save_world
    inc qword ptr [r14+1664]
    call restore_world
    mov qword ptr [r14+1896],7
    mov eax,1
    ret
.Lclosed:
    call restore_world
    xor eax,eax
    ret

check_return:
    mov rax,[r14+1888]
    cmp rax,10
    jne .LbadReturn
    lea rcx,[r14+result]
    mov edx,64
    call evaluate
    jnc .LbadReturn
    mov eax,[rip+.Lport_show]
    call .LscalarPort
    jnc .LbadReturn
    mov [r14+result+96],rax
    cmp rax,1
    jne .LbadReturn
    call return_roles
    jnc .LbadReturn
    lea rdi,[r14+result]
    cmp qword ptr [rdi],1
    jne .LbadReturn
    cmp qword ptr [rdi+8],128
    jne .LbadReturn
    cmp qword ptr [rdi+16],3
    jne .LbadReturn
    mov rax,[rdi+24]
    cmp rax,[rdi+32]
    jae .LbadReturn
    cmp qword ptr [rdi+40],0
    jne .LbadReturn
    mov rax,[rdi+48]
    cmp rax,[rdi+56]
    jne .LbadReturn
    # The saved RIP must be the UD2 after the success INT in World/enter.s.
    lea rax,[rip+.Lrefuse-2]
    cmp rax,[rdi+80]
    jne .LbadReturn
    lea rax,[r14+kernelTop-40]
    cmp rax,[rdi+88]
    jne .LbadReturn
    lea rax,[r14+userTop]
    cmp rax,[rdi+104]
    jne .LbadReturn
    cmp word ptr [rdi+112],0x23
    jne .LbadReturn
    mov eax,[rdi+120]
    and eax,0x67700
    cmp eax,0x200
    jne .LbadReturn
    jmp state_ok
.LbadReturn:
    clc
    ret

# Discard a user turn on a synchronous fault. A Core fault still stops here.
.irp trap,0,1,5,6,7,16,19
.Ltrap\trap:
    xor r8d,r8d
    xor r9d,r9d
    mov ecx,\trap
    jmp .LcutShort
.endr
.irp trap,10,11,12,17
.Ltrap\trap:
    pop r8
    xor r9d,r9d
    mov ecx,\trap
    jmp .LcutShort
.endr

# Keep the raw show value even when a different source supplied it.
return_roles:
    lea rsi,[rip+.LexpectedReturn]
    lea rdi,[rip+.LreturnOps]
check_suppliers:
1:  lodsd
    test eax,eax
    jz 2f
    call .Lfind
    jnc .LbadReturn
    movzx eax,byte ptr [rdi]
    cmp [rdx+4],eax
    jne .LbadReturn
    inc rdi
    mov rcx,[rdx+16]
    test rcx,rcx
    jz .LbadReturn
    lodsd
    cmp eax,[rcx]
    jne .LbadReturn
    mov rcx,[rdx+24]
    test rcx,rcx
    jz .LbadReturn
    lodsd
    cmp eax,[rcx]
    jne .LbadReturn
    jmp 1b
2:  stc
    ret
.LexpectedReturn:
    .ascii "code00000008trap00080008priv00160008took00240008"
    .ascii "wait00320008left00400008from00480008into00560008"
    .ascii "donecode0001doortrap0128userpriv0003timetookwait"
    .ascii "goneleft0000samefromintosentdonedoorfreeusergone"
    .ascii "whensametimeheldfreewhenshowsentheldbacksize0064"
    .long 0
.LreturnOps: .byte 7,7,7,7,7,7,7,7,4,4,4,3,4,4,5,5,5,5,5,4
