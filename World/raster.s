.text
.intel_syntax noprefix

.macro paintSurface
    cld
    test r12,r12
    jz .LpaintDone
    lea r11,[r13-1]
    cmp r11,0x4000000
    jae .LpaintDone
    lea r11,[rbp-1]
    cmp r11,0x4000000
    jae .LpaintDone
.endm

# The right and bottom edges belong to the next box.
.LpaintBox:
    paintSurface
    xor r9d,r9d
    cmp rdi,r9
    cmovl rdi,r9
    cmp rsi,r9
    cmovl rsi,r9
    cmp rdx,r13
    cmovg rdx,r13
    cmp rcx,rbp
    cmovg rcx,rbp
    cmp rdi,rdx
    jge .LpaintDone
    cmp rsi,rcx
    jge .LpaintDone
    sub rdx,rdi
    sub rcx,rsi
    mov r8,rcx
    mov r9,r13
    sub r9,rdx
    imul rsi,r13
    add rdi,rsi
    lea rdi,[r12+rdi*4]
.LpaintRow:
    mov rcx,rdx
    rep stosd
    lea rdi,[rdi+r9*4]
    dec r8
    jnz .LpaintRow
.LpaintDone:
    ret

# Clip the walk, keeping the original first point for signed division.
.macro paintRun start,other,last,delta,slope,span,cross,steep
    mov r11,\start
    mov rcx,\last
    cmp r11,rcx
    jle .LpaintSorted\@
    xchg r11,rcx
.LpaintSorted\@:
    xor eax,eax
    test r11,r11
    cmovs r11,rax
    lea rax,[\span-1]
    cmp rcx,rax
    cmovg rcx,rax
    cmp r11,rcx
    jg .LpaintDone
.LpaintWalk\@:
    mov rax,r11
    sub rax,\start
    imul rax,\slope
    cqo
    idiv \delta
    add rax,\other
    cmp rax,\cross
    jae .LpaintNext\@
    .if \steep
    mov rdx,r11
    imul rdx,r13
    add rax,rdx
    .else
    imul rax,r13
    add rax,r11
    .endif
    mov [r12+rax*4],r8d
.LpaintNext\@:
    inc r11
    cmp r11,rcx
    jle .LpaintWalk\@
    ret
.endm

.LpaintLine:
    paintSurface
    .irp point,rdi,rsi,rdx,rcx
    lea r11,[\point+0x4000000]
    cmp r11,0x8000000
    ja .LpaintDone
    .endr
    mov r8d,eax
    mov r9,rdx
    sub r9,rdi
    mov r10,rcx
    sub r10,rsi
    mov rax,r9
    neg rax
    cmovs rax,r9
    mov r11,r10
    neg r11
    cmovs r11,r10
    cmp rax,r11
    jb .LpaintSteep
    test r9,r9
    jnz .LpaintFlat
    mov r9d,1
.LpaintFlat:
    paintRun rdi,rsi,rdx,r9,r10,r13,rbp,0
.LpaintSteep:
    paintRun rsi,rdi,rcx,r10,r9,rbp,r13,1
.purgem paintRun
.purgem paintSurface
