.intel_syntax noprefix
.include "Reach/receipt.inc"

# Only called on a 42-byte HD node. Report the fields before judging consistency.
.text
.global partition
partition:
    say "HD "
    movzx eax,byte ptr [rsi+40]
    lea rdx,[rip+formats]
    call describe
    say " part="
    mov eax,[rsi+4]
    call hex32
    say " sig="
    movzx eax,byte ptr [rsi+41]
    lea rdx,[rip+kinds]
    call describe
    call next_line
    say "  Start LBA="
    mov rax,[rsi+8]
    call hex64
    say "   Size in LBAs="
    mov rax,[rsi+16]
    call hex64
    call next_line
    cmp byte ptr [rsi+41],2
    je guid
    cmp byte ptr [rsi+41],1
    jne .Lraw
    say "  MBR="
    mov eax,[rsi+24]
    call hex32
.Lraw:
    say "  Signature bytes="
    lea rdx,[rsi+24]
    mov ecx,16
    call raw_bytes
    jmp fields
guid:
    say "  GUID="
    mov eax,[rsi+24]
    call hex32
    say "-"
    mov ax,[rsi+28]
    call hex16
    say "-"
    mov ax,[rsi+30]
    call hex16
    say "-"
    lea rdx,[rsi+32]
    mov ecx,2
    call raw_bytes
    say "-"
    lea rdx,[rsi+34]
    mov ecx,6
    call raw_bytes

fields:
    mov eax,[rsi+4]
    test eax,eax
    jnz .Lnumber
    call next_line
    say "  HD number zero describes a raw device."
    jmp .Lrange
.Lnumber:
    cmp byte ptr [rsi+40],1
    jne .Lrange
    cmp eax,4
    jbe .Lrange
    call next_line
    say "  MBR number exceeds four."
.Lrange:
    mov rax,[rsi+16]
    test rax,rax
    jz .Lempty
    dec rax
    add rax,[rsi+8]
    jc .Loverflow
    cmp qword ptr [rsi+8],0
    jne .Lsignature
    cmp dword ptr [rsi+4],0
    je .Lsignature
    call next_line
    say "  Numbered partition starts at LBA zero."
    jmp .Lsignature
.Lempty:
    call next_line
    say "  Partition size is zero."
    jmp .Lsignature
.Loverflow:
    call next_line
    say "  Last LBA wraps."
.Lsignature:
    movzx eax,byte ptr [rsi+41]
    test eax,eax
    jz .Lnone
    cmp al,2
    ja .Lunknown
    cmp al,[rsi+40]
    je .Lcheck
    call next_line
    say "  Signature type conflicts with partition format."
.Lcheck:
    cmp byte ptr [rsi+41],1
    je .Lmbr
    mov rax,[rsi+24]
    or rax,[rsi+32]
    jnz .Ldone
    call next_line
    say "  GUID is zero."
    ret
.Lmbr:
    mov eax,[rsi+28]
    or rax,[rsi+32]
    jz .Ldone
    call next_line
    say "  Nonzero MBR signature padding."
    ret
.Lnone:
    call next_line
    mov rax,[rsi+24]
    or rax,[rsi+32]
    jnz .Lcontradiction
    say "  No partition signature supplied."
    ret
.Lcontradiction:
    say "  Signature bytes present with type zero."
    ret
.Lunknown:
    call next_line
    say "  Unsupported signature type."
.Ldone:
    ret

# Values outside the two defined formats and three signature kinds stay numeric.
describe:
    push rax
    cmp eax,2
    ja .Lother
    mov rdx,[rdx+rax*8]
    call words
    jmp .LnumberOnly
.Lother:
    say "Unsupported"
.LnumberOnly:
    say "("
    pop rax
    call hex8
    say ")"
    ret

.section .rdata,"a"
.balign 8
formats: .quad other,mbr,gpt
kinds:   .quad none,mbr,uuid
other:   .asciz "Unsupported"
mbr:     .asciz "MBR"
gpt:     .asciz "GPT"
none:    .asciz "None"
uuid:    .asciz "GUID"
