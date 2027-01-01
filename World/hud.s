.intel_syntax noprefix
.text

.macro hudBox x,y,w,h,color
    lea edi,[rbx+\x]
    lea esi,[r15+\y]
    lea edx,[rdi+\w]
    lea ecx,[rsi+\h]
    mov eax,\color
    call .LpaintBox
.endm

.macro hudText x,y,label,color
    lea edi,[rbx+\x]
    lea esi,[r15+\y]
    lea rcx,[rip+\label]
    mov edx,\color
    call .LhudWord
.endm

.macro hudAxis x,label,offset
    hudText \x,37,\label,0x9dddc5
    mov eax,[r14+draft+\offset]
    mov rdi,rsp
    call .LhudDigits
    mov byte ptr [rdi],0
    lea edi,[rbx+\x+16]
    lea esi,[r15+37]
    mov rcx,rsp
    mov edx,0xf1f7f2
    call .LhudWord
.endm

.Lhud:
    push rbx
    push r15
    sub rsp,40
    mov ebx,18
    mov r15d,18
    hudBox 0,0,344,62,0x182e36
    hudBox 0,0,3,62,0x9dddc5
    hudText 16,11,.LhudName,0xf1f7f2
    hudAxis 16,.LhudX,492
    hudAxis 118,.LhudY,504
    hudAxis 210,.LhudZ,496
    hudText 308,37,.LhudUnit,0xa9bfbd

    movzx eax,byte ptr [r14+draft+500]
    and eax,15
    mov [rsp+24],eax
    imul eax,eax,45
    shr eax,1
    mov rdi,rsp
    call .LhudDigits
    test dword ptr [rsp+24],1
    jz .LhudWhole
    mov ax,0x352e
    stosw
.LhudWhole:
    mov ax,127
    stosw
    sub rdi,rsp
    dec edi
    imul edi,edi,-12
    add edi,350
    mov esi,29
    mov rcx,rsp
    mov edx,0x9dddc5
    call .LhudWord

    mov dword ptr [rsp+28],0
.LhudTick:
    mov eax,[rsp+28]
    lea edi,[rax+rax*2]
    lea edi,[rdi*2+166]
    mov esi,34
    mov ecx,38
    test eax,3
    jnz .LhudPitch
    sub esi,2
    add ecx,2
.LhudPitch:
    lea edx,[rdi+3]
    cmp eax,[rsp+24]
    mov eax,0x587778
    jne .LhudMark
    mov eax,0x9dddc5
    mov esi,29
    mov ecx,43
.LhudMark:
    call .LpaintBox
    inc dword ptr [rsp+28]
    cmp dword ptr [rsp+28],16
    jb .LhudTick

    mov ebx,r13d
    shr ebx,1
    sub ebx,283
    lea r15d,[rbp-56]
    hudBox 0,0,566,38,0x182e36
    hudBox 14,6,62,26,0x335055
    hudBox 154,6,50,26,0x335055
    hudBox 282,6,50,26,0x335055
    hudBox 470,6,26,26,0x335055
    hudText 22,12,.LhudWalkKeys,0xb3f0d6
    hudText 86,12,.LhudWalk,0xe0edea
    hudText 162,12,.LhudTurnKeys,0xb3f0d6
    hudText 214,12,.LhudTurn,0xe0edea
    hudText 290,12,.LhudLiftKeys,0xb3f0d6
    hudText 342,12,.LhudLift,0xe0edea
    hudText 478,12,.LhudHideKey,0xb3f0d6
    hudText 506,12,.LhudHide,0xe0edea
    add rsp,40
    pop r15
    pop rbx
    ret

.purgem hudBox
.purgem hudText
.purgem hudAxis

.LhudDigits:
    test eax,eax
    jns .LhudPositive
    mov byte ptr [rdi],45
    inc rdi
    neg eax
.LhudPositive:
    mov r8d,10
    xor ecx,ecx
.LhudDivide:
    xor edx,edx
    div r8d
    push rdx
    inc ecx
    test eax,eax
    jnz .LhudDivide
.LhudPut:
    pop rax
    add al,48
    stosb
    loop .LhudPut
    ret

# One character byte and seven row bytes. Each lit bit covers a 2 by 2 square.
.LhudWord:
    push rbx
    push r15
    sub rsp,40
    mov r15,rcx
    mov [rsp],edi
    mov [rsp+4],esi
    mov [rsp+8],edx
.LhudLetter:
    mov al,[r15]
    inc r15
    test al,al
    jz .LhudDone
    lea rdx,[rip+.LhudFont]
.LhudFind:
    cmp byte ptr [rdx],0
    je .LhudSpace
    cmp al,[rdx]
    je .LhudFound
    add rdx,8
    jmp .LhudFind
.LhudFound:
    mov rbx,[rdx]
    mov eax,[rsp+4]
    mov [rsp+12],eax
.LhudRow:
    shr rbx,8
    jz .LhudSpace
    mov eax,[rsp]
    mov [rsp+16],eax
.LhudPixel:
    test bl,16
    jz .LhudOff
    mov edi,[rsp+16]
    mov esi,[rsp+12]
    lea edx,[rdi+2]
    lea ecx,[rsi+2]
    mov eax,[rsp+8]
    call .LpaintBox
.LhudOff:
    shl bl,1
    add dword ptr [rsp+16],2
    mov eax,[rsp+16]
    sub eax,[rsp]
    cmp eax,10
    jb .LhudPixel
    add dword ptr [rsp+12],2
    jmp .LhudRow
.LhudSpace:
    add dword ptr [rsp],12
    jmp .LhudLetter
.LhudDone:
    add rsp,40
    pop r15
    pop rbx
    ret

.LhudName:     .asciz "Esvri"
.LhudX:        .asciz "X"
.LhudY:        .asciz "Y"
.LhudZ:        .asciz "Z"
.LhudUnit:     .asciz "mm"
.LhudWalkKeys: .asciz "WASD"
.LhudTurnKeys: .asciz "Q E"
.LhudLiftKeys: .asciz "R V"
.LhudHideKey:  .asciz "H"
.LhudWalk:     .asciz "Move"
.LhudTurn:     .asciz "Turn"
.LhudLift:     .asciz "Rise/Fall"
.LhudHide:     .asciz "Hide"

.LhudFont:
    .byte '0',14,17,19,21,25,17,14
    .byte '1',4,12,4,4,4,4,14
    .byte '2',14,17,1,2,4,8,31
    .byte '3',30,1,1,14,1,1,30
    .byte '4',2,6,10,18,31,2,2
    .byte '5',31,16,16,30,1,1,30
    .byte '6',6,8,16,30,17,17,14
    .byte '7',31,1,2,4,8,8,8
    .byte '8',14,17,17,14,17,17,14
    .byte '9',14,17,17,15,1,2,12
    .byte '-',0,0,0,14,0,0,0
    .byte '.',0,0,0,0,0,12,12
    .byte '/',1,1,2,4,8,16,16
    .byte 127,12,18,12,0,0,0,0
    .byte 'A',14,17,17,31,17,17,17
    .byte 'D',30,17,17,17,17,17,30
    .byte 'E',31,16,16,30,16,16,31
    .byte 'F',31,16,16,30,16,16,16
    .byte 'H',17,17,17,31,17,17,17
    .byte 'M',17,27,21,21,17,17,17
    .byte 'Q',14,17,17,17,21,18,13
    .byte 'R',30,17,17,30,20,18,17
    .byte 'S',15,16,16,14,1,1,30
    .byte 'T',31,4,4,4,4,4,4
    .byte 'V',17,17,17,17,17,10,4
    .byte 'W',17,17,17,21,21,21,10
    .byte 'X',17,17,10,4,10,17,17
    .byte 'Y',17,17,10,4,4,4,4
    .byte 'Z',31,1,2,4,8,16,31
    .byte 'a',0,0,14,1,15,17,15
    .byte 'd',1,1,15,17,17,17,15
    .byte 'e',0,0,14,17,31,16,14
    .byte 'i',4,0,12,4,4,4,14
    .byte 'l',12,4,4,4,4,4,14
    .byte 'm',0,0,26,21,21,21,21
    .byte 'n',0,0,30,17,17,17,17
    .byte 'o',0,0,14,17,17,17,14
    .byte 'r',0,0,22,25,16,16,16
    .byte 's',0,0,15,16,14,1,30
    .byte 'u',0,0,17,17,17,17,15
    .byte 'v',0,0,17,17,17,10,4
    .byte 0
