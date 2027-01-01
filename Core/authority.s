.text
# Six offers at intake+64, checked addresses, spans and masks at intake+256.
pack_world:
    # The index will be rebuilt from a supervisor list on every visit.
    .irp id,7,8,9,11,12,17,18,19,20,21,22,31
        cmp qword ptr [r14+sections+16*\id+8],0
        setne byte ptr [r14+intake+208+\id]
    .endr

    lea rax,[rip+supervisor]
    sub rax,[r14+72]
    shr rax,12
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

    # No grant may change the offered address or exceed its span.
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
    ja .Lclosed
    mov rax,[rdi+rbx*8+96]
    test ebx,ebx
    jz .LreadGrant
    btr rax,63
    jnc .Lclosed
    cmp ebx,1
    je .LreadGrant
    cmp rax,7
    je .Lchecked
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
    inc ecx
    cmp ecx,ebp
    jb .LcheckList
    lea r8,[r14+userBook]
    mov r9d,16
.Lunseal:
    call leaf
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
    mov qword ptr [r14+1824],1
    call change_pages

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

# Keep the physical frame. Only the checked columns supply the new flags.
change_pages:
    lea rsi,[r14+intake+256]
    xor ebx,ebx
.LgrantRange:
    mov r8,[rsi+rbx*8]
    mov r9,[rsi+rbx*8+48]
    mov r10,[rsi+rbx*8+96]
    cmp qword ptr [r14+1824],0
    jne .LsetPage
    mov r10d,1
    test ebx,ebx
    jz .LsetPage
    bts r10,63
    cmp ebx,1
    je .LsetPage
    or r10,2
.LsetPage:
    call leaf
    mov rax,[rdi]
    test al,1
    jz .Lafter
    and rax,-4096
    btr rax,63
    or rax,r10
    mov [rdi],rax
    cmp qword ptr [r14+1824],0
    jne .Lchanged
    test byte ptr [rdi],4
    jz .Lchanged
    inc qword ptr [r14+result+40]
.Lchanged:
    invlpg [r8]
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
    say returned
    number cpl,[r14+result+16]
    number vector,[r14+result+8]
    number elapsed,[r14+result+24]
    field error,[r14+result+64]
    field fault,[r14+result+72]
    say eol
    mov rax,[r14+1888]
    lea rcx,[r14+result]
    mov edx,64
    call evaluate
    jnc .Lclosed
    answer show
    mov [r14+result+96],rax
    cmp qword ptr [r14+result+8],128
    jne .Lclosed
    cmp qword ptr [r14+result],0
    je .Lreject
    cmp qword ptr [r14+result],1
    jne .Lclosed
    cmp rax,1
    jne .Lclosed

    # Core supplies the address, pitch and row count.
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
    inc qword ptr [r14+1664]
    say frame
    number frames,[r14+1664]
    number tick,[r14+1760]
    say eol
    ret
.Lreject:
    cmp qword ptr [r14+1664],0
    je .Lclosed
    say rejected
    ret
.Lclosed:
    mov qword ptr [r14+1840],1
    say denied
    ret

.Lmsg_frame: .asciz "FRAME"
.Lmsg_frames: .asciz " N="
.Lmsg_rejected: .asciz "SKIP frame\r\n"
.Lmsg_denied: .asciz "SKIP closed\r\n"
.Lmsg_returned: .asciz "Return"
.Lmsg_cpl: .asciz " CPL="
.Lmsg_vector: .asciz " VECTOR="
.Lmsg_elapsed: .asciz " TICKS="
.Lmsg_error: .asciz " ERROR="
.Lmsg_fault: .asciz " ADDRESS="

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
