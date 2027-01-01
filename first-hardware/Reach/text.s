.intel_syntax noprefix
.include "Reach/receipt.inc"

.text
.global put,words,next_line,hex8,hex16,hex32,hex64,raw_bytes

# The last three cells are for CR, LF and NUL in the wide copy.
put:
    mov r9d,[rbx+ROW]
    cmp r9d,CAPACITY
    jae .Lclip
    mov r10d,[rbx+COL]
    cmp r10d,WIDTH-3
    jae .Lclip
    imul r9d,r9d,WIDTH
    add r9d,r10d
    mov [rbx+r9+LINES],al
    inc dword ptr [rbx+COL]
    ret
.Lclip:
    mov dword ptr [rbx+CLIPPED],1
    ret
next_line:
    mov dword ptr [rbx+COL],0
    cmp dword ptr [rbx+ROW],CAPACITY
    jae .Lclip
    inc dword ptr [rbx+ROW]
    ret

words:
    mov al,[rdx]
    test al,al
    jz .Lend
    call put
    inc rdx
    jmp words
.Lend:
    ret

hex8:
    shl rax,56
    mov ecx,2
    jmp digits
hex16:
    shl rax,48
    mov ecx,4
    jmp digits
hex32:
    shl rax,32
    mov ecx,8
    jmp digits
hex64:
    mov ecx,16
digits:
    lea rdx,[rip+alphabet]
    mov r8,rax
.Ldigit:
    rol r8,4
    mov eax,r8d
    and eax,15
    mov al,[rdx+rax]
    call put
    dec ecx
    jnz .Ldigit
    ret

# Use memory order for byte strings, including the last eight bytes of a GUID.
raw_bytes:
    test ecx,ecx
    jz .Lend
.Lraw:
    push rcx
    push rdx
    mov al,[rdx]
    call hex8
    pop rdx
    pop rcx
    inc rdx
    dec ecx
    jnz .Lraw
    ret

.section .rdata,"a"
alphabet: .ascii "0123456789ABCDEF"
