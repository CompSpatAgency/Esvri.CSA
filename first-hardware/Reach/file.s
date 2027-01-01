.intel_syntax noprefix
.include "Reach/receipt.inc"

.equ FILE_LIMIT,256
.equ PIECES,4

.text
.global file_path,compare_path
file_path:
    mov rsi,[rbx+SUFFIX]
    test rsi,rsi
    jz .Lmissing
    line "F  Loaded Image file suffix"
    mov rax,rsi
    add rax,FILE_LIMIT
    jc .Lwrap
    xor ebp,ebp
    mov r15d,PIECES
file_node:
    say "F+"
    mov eax,ebp
    call hex16
    say " "
    cmp ebp,FILE_LIMIT-4
    ja .Lheader
    movzx r14d,word ptr [rsi+2]
    cmp r14d,4
    jb .Lshort
    lea eax,[rbp+r14]
    cmp eax,FILE_LIMIT
    ja .Lbounds
    cmp byte ptr [rsi],0x7f
    je file_end
    test r15d,r15d
    jz .Lcount
    dec r15d
    cmp word ptr [rsi],0x0404
    jne .Ltype
    test r14d,1
    jnz .Lodd
    cmp r14d,6
    jb .Lsmall
    cmp r14d,118
    ja .Llong
    cmp r14d,6
    je .Lsingle
    say "len="
    mov eax,r14d
    call hex16
    say " ["
    mov edi,4
file_char:
    movzx eax,word ptr [rsi+rdi]
    test eax,eax
    jz .Learly
    cmp eax,32
    jb .Lunsafe
    cmp eax,126
    ja .Lunsafe
    call put
    mov ecx,[rbx+COMPARED]
    cmp ecx,OFFSET FLAT:expected_size
    jae .Ldiff
    lea rdx,[rip+expected]
    cmp al,[rdx+rcx]
    je .Ladvance
.Ldiff:
    mov dword ptr [rbx+DIFFERENT],1
.Ladvance:
    inc dword ptr [rbx+COMPARED]
    add edi,2
    lea eax,[rdi+2]
    cmp eax,r14d
    jb file_char
    line "]"
    cmp word ptr [rsi+rdi],0
    jne .Lterm
    add ebp,r14d
    add rsi,r14
    jmp file_node

file_end:
    cmp r14d,4
    jne .LendSize
    cmp byte ptr [rsi+1],1
    je .Lmultiple
    cmp byte ptr [rsi+1],0xff
    jne .LbadEnd
    test ebp,ebp
    jz .LnoName
    lea eax,[rbp+4]
    mov [rbx+F_SIZE],eax
    cmp dword ptr [rbx+COMPARED],OFFSET FLAT:expected_size
    jne .Lother
    cmp dword ptr [rbx+DIFFERENT],0
    jne .Lother
    line "END  Exact packaged suffix"
    ret
.Lother:
    say "END  Spelling differs from "
    lea rdx,[rip+expected]
    call words
    jmp next_line

.Lmissing:
    line "F  No Loaded Image file suffix."
    ret
.Lwrap:
    line "F address wraps within walk limit."
    ret
.Lheader:
    line "No room for end header within 0100 hex bytes."
    ret
.Lshort:
    say "Length below 0004. Got "
    jmp .Llength
.Lbounds:
    say "Beyond 0100 hex byte limit. Length "
    jmp .Llength
.Lcount:
    line "More than four file nodes."
    ret
.Ltype:
    say "Expected file node 04/04. Got "
    mov al,[rsi]
    call hex8
    say "/"
    mov al,[rsi+1]
    call hex8
    jmp next_line
.Lodd:
    say "Odd file node length "
    jmp .Llength
.Lsmall:
    line "No space for file terminator."
    ret
.Lsingle:
    cmp word ptr [rsi+4],0
    jne .Lterm
    line "Empty file node."
    ret
.Lterm:
    line "File node lacks final NUL."
    ret
.Llong:
    say "File node over 0076. Got "
    jmp .Llength
.Learly:
    line "]"
    say "  Embedded NUL at F+"
    jmp .Loffset
.Lunsafe:
    line "]"
    say "  Unsupported code unit "
    mov ax,[rsi+rdi]
    call hex16
    say " at F+"
.Loffset:
    lea eax,[rbp+rdi]
    call hex16
    jmp next_line
.LendSize:
    say "End needs 0004. Got "
.Llength:
    mov eax,r14d
    call hex16
    jmp next_line
.Lmultiple:
    line "More than one file instance."
    ret
.LbadEnd:
    line "Unknown file end subtype."
    ret
.LnoName:
    line "END  No file nodes."
    ret

# RDI is the borrowed image path. Stop at the first unequal byte, including
# header bytes. Never use a length from this third path to drive the comparison.
compare_path:
    mov eax,[rbx+D_END]
    add eax,[rbx+F_SIZE]
    add rax,rdi
    jc .LcompareWrap
    mov rsi,[rbx+DEVICE]
    mov ecx,[rbx+D_END]
    repe cmpsb
    jne .LdeviceDiff
    mov rsi,[rbx+SUFFIX]
    mov ecx,[rbx+F_SIZE]
    repe cmpsb
    jne .LfileDiff
    line "Load bytes match D (without END) + F."
    stc
    ret
.LdeviceDiff:
    sub rsi,[rbx+DEVICE]
    say "Full load path differs at D+"
    jmp .Lwhere
.LfileDiff:
    sub rsi,[rbx+SUFFIX]
    say "Full load path differs at F+"
.Lwhere:
    lea eax,[rsi-1]
    call hex16
    say "  Load byte="
    mov al,[rdi-1]
    call hex8
    call next_line
    clc
    ret
.LcompareWrap:
    line "Full load path address wraps."
    clc
    ret

.section .rdata,"a"
expected: .asciz "\\EFI\\BOOT\\BOOTX64.EFI"
.equ expected_size,.-expected-1
