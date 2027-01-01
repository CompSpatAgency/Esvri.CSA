.intel_syntax noprefix
.text

# Q35 root bus, function zero. Both selectors go back where we found them.
sample_video:
    mov dx,0xcf8
    in eax,dx
    mov r10d,eax
    mov r8d,0x80000000
.LvideoSlot:
    mov eax,r8d
    call .LvideoConfig
    cmp eax,0x11111234
    jne .LvideoNext
    lea eax,[r8+8]
    call .LvideoConfig
    shr eax,16
    cmp eax,0x0300
    je .LvideoFound
.LvideoNext:
    add r8d,0x800
    cmp r8d,0x80010000
    jb .LvideoSlot
    jmp .LvideoAbsent

.LvideoConfig:
    mov dx,0xcf8
    out dx,eax
    mov dx,0xcfc
    in eax,dx
    ret

.LvideoFound:
    lea eax,[r8+4]
    call .LvideoConfig
    and eax,3
    cmp eax,3
    jne .LvideoAbsent
    lea eax,[r8+16]
    call .LvideoConfig
    test al,7
    jnz .LvideoAbsent
    and eax,-16
    jz .LvideoAbsent
    lea r9,[r14+1536]
    mov [r9],rax

    mov dx,0x1ce
    in ax,dx
    mov r11w,ax
    lea r8,[rip+.LvideoFields]
    xor ecx,ecx
.LvideoFact:
    movzx eax,byte ptr [r8+rcx]
    out dx,ax
    inc dx
    in ax,dx
    dec dx
    mov [r9+rcx*8+8],rax
    inc ecx
    cmp ecx,9
    jb .LvideoFact
    mov ax,r11w
    out dx,ax
    shl qword ptr [r9+40],16
    stc
    jmp .LvideoRestore
.LvideoAbsent:
    clc
.LvideoRestore:
    mov dx,0xcf8
    mov eax,r10d
    out dx,eax
    ret

# Width, height, pitch in pixels, bpp, 64 KiB banks, flags, pan X/Y, ID.
.LvideoFields:
    .byte 1,2,6,3,10,4,8,9,0
