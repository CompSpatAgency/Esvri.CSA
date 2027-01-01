.intel_syntax noprefix
.text

# Pulse hands us a section. The first visit has no world or picture yet.
world_visit:
    push r12
    push r14
    cmp qword ptr [r14+1840],0
    jne .LleaveWorld
    cmp qword ptr [r14+40],0
    jne .Lafter
    mov rdx,cr3
    cmp rdx,[r14+56]
    jne .Lafter
    cmp qword ptr [r14+1616],0
    jne .LvisitInput
    call sample_video
    jnc .LnoVideo
    mov rax,[r12]
    mov [r14+1656],rax
    say video
    field bar,[r14+1536]
    number width,[r14+1544]
    number height,[r14+1552]
    number pitch,[r14+1560]
    number bpp,[r14+1568]
    number tick,[r14+1656]
    say eol
.LvisitInput:
    mov rax,[r14+1088]
    lea rcx,[r14+1536]
    mov edx,128
    call evaluate
    jnc .LnoVideo
    get gate
    mov [r14+1880],rax
    get make
    test rax,rax
    jz .Linput
    cmp rax,1
    jne .LnoVideo
    cmp qword ptr [r14+1616],0
    jne .LnoVideo
    get base
    mov [r14+1616],rax
    get span
    mov [r14+1624],rax
    get vpag
    mov [r14+1680],rax
    get next
    mov [r14+1688],rax
    call open_surface
    say surface
    field world,[r14+1616]
    number span,[r14+1624]
    say eol
    call pack_world
    xor eax,eax
    jmp .Ladmit
.Linput:
    cmp qword ptr [r14+1664],0
    je .LnoVideo
    get char
    test rax,rax
    jz .Lunknown
    cmp rax,127
    ja .Lunknown
.Ladmit:
    mov [r14+1832],rax
    call authorize
    jmp .LleaveWorld
.Lunknown:
    say ignored
    number scan,[r14+1648]
    say eol
.LleaveWorld:
    pop r14
    pop r12
    ret

open_surface:
    # Validate both writers against the sampled device and the final RAM map.
    mov r8,[r14+1616]
    mov r9,[r14+1624]
    test r8d,4095
    jnz .LnoVideo
    cmp r8,0x100000
    jb .LnoVideo
    cmp r9,2
    jb .LnoVideo
    cmp r9,2251
    ja .LnoVideo
    call validate_span
    jnc .LnoVideo
    cmp r9,[r14+136]
    ja .LnoVideo
    mov rax,[r14+1544]
    mov rdx,[r14+1552]
    cmp rax,800
    jb .LnoVideo
    cmp rax,1920
    ja .LnoVideo
    cmp rdx,600
    jb .LnoVideo
    cmp rdx,1200
    ja .LnoVideo
    cmp rax,[r14+1560]
    ja .LnoVideo
    cmp qword ptr [r14+1568],32
    jne .LnoVideo
    mov rcx,[r14+1584]
    and ecx,3
    cmp ecx,1
    jne .LnoVideo
    mov rcx,[r14+1592]
    or rcx,[r14+1600]
    jnz .LnoVideo
    mov rcx,[r14+1608]
    sub rcx,0xb0c0
    cmp rcx,5
    ja .LnoVideo
    imul rax,rdx
    lea rax,[rax*4+4095]
    shr rax,12
    inc rax
    cmp rax,[r14+1624]
    jne .LnoVideo
    imul rdx,[r14+1560]
    lea rdx,[rdx*4+4095]
    shr rdx,12
    cmp rdx,[r14+1680]
    jne .LnoVideo
    cmp rdx,2304
    ja .LnoVideo
    shl rdx,12
    cmp rdx,[r14+1576]
    ja .LnoVideo
    mov rax,[r14+1536]
    test eax,4095
    jnz .LnoVideo
    mov ecx,0x80000000
    cmp rax,rcx
    jb .LnoVideo
    add rax,rdx
    mov ecx,0xfee00000
    cmp rax,rcx
    ja .LnoVideo

    mov r8,worldBase
    mov r9,[r14+1616]
    mov r10,[r14+1624]
    mov r11,nx+3
    call map_rows
    mov r8,videoBase
    mov r9,[r14+1536]
    mov r10,[r14+1680]
    mov r11,nx+27
    call map_rows

    mov rdi,worldBase
    mov rcx,[r14+1624]
    shl rcx,9
    xor eax,eax
    rep stosq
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

map_rows:
    call leaf
    cmp qword ptr [rdi],0
    jne .LnoVideo
    mov rax,r9
    or rax,r11
    mov [rdi],rax
    invlpg [r8]
    add r9,4096
    add r8,4096
    dec r10
    jnz map_rows
    ret

.LnoKeyboard:
    say keys
    jmp .Lhalt
.LnoVideo:
    say badScreen
    jmp .Lhalt

.Lmsg_keys: .asciz "STOP keyboard\r\n"
.Lmsg_badScreen: .asciz "STOP display\r\n"
.Lmsg_video: .asciz "VGA"
.Lmsg_surface: .asciz "Surface"
.Lmsg_width: .asciz " WIDTH="
.Lmsg_height: .asciz " HEIGHT="
.Lmsg_pitch: .asciz " PITCH="
.Lmsg_bpp: .asciz " BPP="
.Lmsg_ignored: .asciz "SKIP"
.Lmsg_scan: .asciz " SCAN="
.Lmsg_bar: .asciz " BAR="
.Lmsg_world: .asciz " WORLD="
