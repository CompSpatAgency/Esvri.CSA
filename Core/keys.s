.intel_syntax noprefix
.text
.set keyTail,1700

key_init:
    mov byte ptr [r14+keyTail],0
    call .LkeyReady
    jnc .LkeyFail
    mov al,0xad
    out 0x64,al
    mov ecx,64
.LkeyDrain:
    in al,0x64
    test al,1
    jz .LkeyMode
    in al,0x60
    loop .LkeyDrain
    jmp .LkeyFail
.LkeyMode:
    call .LkeyReady
    jnc .LkeyFail
    mov al,0x20
    out 0x64,al
    call .LkeyReply
    jnc .LkeyFail
    # Poll the first port with set 2 translated to set 1. Leave A20 alone.
    and al,0xec
    or al,0x40
    mov dl,al
    call .LkeyReady
    jnc .LkeyFail
    mov al,0x60
    out 0x64,al
    call .LkeyReady
    jnc .LkeyFail
    mov al,dl
    out 0x60,al
    .irp byte,0xf0,0x02,0xf4
        call .LkeyReady
        jnc .LkeyFail
        mov al,\byte
        out 0x60,al
        call .LkeyReply
        jnc .LkeyFail
        cmp al,0xfa
        jne .LkeyFail
    .endr
    stc
    ret
.LkeyFail:
    clc
    ret
.LkeyReady:
    mov ecx,4096
.LkeyBusy:
    in al,0x64
    test al,2
    jz .LkeyClear
    loop .LkeyBusy
    jmp .LkeyFail
.LkeyClear:
    stc
    ret
.LkeyReply:
    mov ecx,4096
.LkeyRead:
    in al,0x64
    test al,1
    jz .LkeyAgain
    mov ah,al
    in al,0x60
    test ah,0xe0
    jz .LkeyClear
.LkeyAgain:
    loop .LkeyRead
    jmp .LkeyFail

# Extended keys can straddle two timer visits.
key_poll:
    mov ecx,32
.LkeyByte:
    in al,0x64
    test al,1
    jz .LnoMake
    mov ah,al
    in al,0x60
    test ah,0xe0
    jnz .LkeySkip
    cmp byte ptr [r14+keyTail],0
    je .LkeyStart
    dec byte ptr [r14+keyTail]
    jmp .LkeySkip
.LkeyStart:
    cmp al,0xe0
    je .LkeyPair
    cmp al,0xe1
    je .LkeyPause
    test al,0x80
    jnz .LkeySkip
    movzx eax,al
    ret
.LkeyPair:
    mov byte ptr [r14+keyTail],1
    jmp .LkeySkip
.LkeyPause:
    mov byte ptr [r14+keyTail],5
.LkeySkip:
    loop .LkeyByte
.LnoMake:
    xor eax,eax
    ret
