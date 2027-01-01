.intel_syntax noprefix
.include "Reach/receipt.inc"
.bss
.balign 16
.global system_table_saved,image_saved,trial_ok,plan,permit,files,live_use
system_table_saved: .quad 0
image_saved: .quad 0
trial_ok: .quad 0
trial_data:
permit: .zero 64
live_use: .quad 0
root: .quad 0
child: .quad 0
count: .quad 0
ledger: .zero 32
plan: .zero 960
cols: .zero 48
files: .zero 3*65544
trial_end:
.section .rdata,"a"
.balign 8
names:
.word 92,'E','S','V','R','I',92,'C','O','R','E','.','E','L','F',0
.word 92,'E','S','V','R','I',92,'R','U','L','E','.','C','A','T',0
.word 92,'E','S','V','R','I',92,'L','O','O','M','.','C','A','T',0
cols_in: .ascii "destfromtakeneedroomattr"
sizes: .long elf_end-elf,rule_end-rule,book_end-book
members: .long elf-members,rule-members,book-members
open_roles: .ascii "tiedfromcurrsamebornthis"
    .long 0
open_rule: .incbin "Reach/Open.esvri"
open_end:
.global elf,rule,book
elf: .incbin "CORE.ELF"
elf_end:
rule: .incbin "RULE.CAT"
rule_end:
book: .incbin "LOOM.CAT"
book_end:
.if (elf_end-elf)>65536 || (rule_end-rule)>65536 || (book_end-book)>65536
.error "Companion exceeds the trial buffer"
.endif

.text
.global trial
trial:
    xor eax,eax
    xchg rax,[rbx+VOLUME]
    test rax,rax
    jz .Lspent
    cmp rax,rcx
    jne .Lspent
    xor eax,eax
    xchg rax,[rbx+MINT]
    cmp rax,[rip+active]
    jne .Lspent
    push rbp
    push r12
    push rsi
    push rdi
    push r13
    push r14
    push r15
    sub rsp,64
    cld
    mov r13,rcx
    lea rdi,[rip+trial_data]
    xor eax,eax
    mov [rip+trial_ok],rax
    mov ecx,trial_end-trial_data
    rep stosb
    lea r14,[rip+permit]
    mov rax,[rbx+ISSUED]
    mov [r14],rax
    mov rax,[rip+active]
    mov [r14+8],rax
    mov rax,[rbx+BOUND]
    mov [r14+16],rax
    mov rax,[rbx+IMAGE]
    mov rax,[rax+24]
    mov [r14+24],rax
    mov [r14+32],r13
    mov rax,[rbx+STATE]
    mov [r14+40],rax
    mov rax,[rbx+OUTCOME]
    mov [r14+48],rax
    mov rax,[rbx+ANSWER]
    mov [r14+56],rax
    mov rcx,r14
    mov edx,64
    lea r8,[rip+open_rule]
    mov r9d,open_end-open_rule
    call loom
    cmp rax,1
    jne .Lbind
    lea r15,[rip+loom_space]
    lea rsi,[rip+open_roles]
    call check_roles
    jnc .Lbind
    mov rax,[rip+active]
    test rax,rax
    jz .Lbind
    cmp rax,[rbx+OBSERVED]
    jne .Lbind
    cmp rax,[r14]
    jne .Lbind
    mov [rip+live_use],rax
    xor edx,edx
    xchg [rip+live_use],rdx
    cmp rdx,rax
    jne .Lbind
    cmp r13,[r14+32]
    jne .Lbind
    mov rax,[rbx+IMAGE]
    mov rcx,[rax+24]
    cmp rcx,[rbx+HANDLE]
    jne .Lbind
    cmp rcx,[r14+16]
    jne .Lbind
    mov rdx,[rax+32]
    cmp rdx,[rbx+SUFFIX]
    jne .Lbind
    lea rsi,[rbx+INPUT]
    mov rdi,[rbx+DEVICE]
    mov ecx,70
    repe cmpsb
    jne .Lbind
    mov rdi,rdx
    mov ecx,52
    repe cmpsb
    jne .Lbind
    lea rsi,[rbx+INPUT]
    mov rdi,[rbx+ORIGINAL]
    mov ecx,66
    repe cmpsb
    jne .Lbind
    add rsi,4
    mov ecx,52
    repe cmpsb
    jne .Lbind
    cmp qword ptr [r13],0x10000
    jne .Lbind
    cmp qword ptr [r13+8],0
    je .Lbind
    mov rcx,r13
    lea rdx,[rip+root]
    call [rcx+8]
    test rax,rax
    jnz .Lvol
    mov r13,[rip+root]
    test r13,r13
    jz .Lvol
    cmp qword ptr [r13+16],0
    je .LbrokenRoot
    line "OpenVolume once on this DeviceHandle. Read only."
    xor ebp,ebp
.Lnext:
    cmp qword ptr [r13+8],0
    je .LnoFile
    imul r8d,ebp,32
    lea rax,[rip+names]
    add r8,rax
    mov rcx,r13
    lea rdx,[rip+child]
    mov qword ptr [rdx],0
    mov r9d,1
    mov qword ptr [rsp+32],0
    call [rcx+8]
    test rax,rax
    jnz .LnoFile
    mov r14,[rip+child]
    test r14,r14
    jz .LnoFile
    cmp r14,r13
    je .LnoFile
    cmp qword ptr [r14+16],0
    je .LnoFile
    cmp qword ptr [r14+32],0
    je .LreadFail
    lea rax,[rip+sizes]
    mov r15d,[rax+rbp*4]
    lea rax,[r15+1]
    mov [rip+count],rax
    imul edi,ebp,65544
    lea rax,[rip+files]
    add rdi,rax
    mov r8,rdi
    mov rcx,r14
    lea rdx,[rip+count]
    call [rcx+32]
    test rax,rax
    jnz .LreadFail
    cmp [rip+count],r15
    jne .Llength
    mov rcx,r14
    lea rdx,[rip+count]
    mov qword ptr [rdx],1
    lea r8,[rdi+r15]
    call [rcx+32]
    test rax,rax
    jnz .LreadFail
    cmp qword ptr [rip+count],0
    jne .Llength
    lea rsi,[rip+members]
    movsxd rax,dword ptr [rsi+rbp*4]
    add rsi,rax
    mov rcx,r15
    repe cmpsb
    jne .Lmixed
    mov rcx,r14
    call [rcx+16]
    mov qword ptr [rip+child],0
    test rax,rax
    jnz .LfileClose
    call .Lname
    say " verified. Bytes="
    mov rax,r15
    call hex32
    call next_line
    inc ebp
    cmp ebp,3
    jb .Lnext
    mov rcx,r13
    call [rcx+16]
    mov qword ptr [rip+root],0
    test rax,rax
    jnz .LrootClose
    mov qword ptr [rip+permit+32],0
    xor r13d,r13d
    call build_plan
    test eax,eax
    jnz .LplanFail
    line "LOAD OK   RX and RW copied and checked. Files closed."
    call panel
    jmp .Lrelease
.LplanFail:
    mov ebp,eax
    say "STOP load plan. Code="
    mov eax,ebp
    call hex8
    call next_line
.Lrelease:
    call release_plan
    jmp .Lleave
.Lvol:
    call remember_error
    line "STOP OpenVolume failed or returned no root."
    jmp .Lleave
.Lbind:
    line "STOP interface or supplying handle changed. No open."
    jmp .Lleave
.LbrokenRoot:
    line "STOP invalid root. Close unavailable."
    jmp .Lleave
.LnoFile:
    call remember_error
    call .Lname
    line " STOP file unavailable."
    jmp .LcloseRoot
.Llength:
    call .Lname
    line " STOP length or EOF."
    jmp .Ldiscard
.Lmixed:
    call .Lname
    line " STOP content differs from this build."
    jmp .Ldiscard
.LreadFail:
    call remember_error
    call .Lname
    line " STOP read failed."
.Ldiscard:
    mov rcx,r14
    call [rcx+16]
    test rax,rax
    jz .LcloseRoot
.LfileClose:
    call remember_error
    line "STOP file close failed."
.LcloseRoot:
    mov rcx,r13
    call [rcx+16]
    test rax,rax
    jz .Lleave
.LrootClose:
    call remember_error
    line "STOP volume close failed."
.Lleave:
    xor eax,eax
    mov [rip+child],rax
    mov [rip+root],rax
    mov [rip+permit+32],rax
    mov [rip+live_use],rax
    mov [rip+plan+944],rax
    mov [rip+plan+952],rax
    add rsp,64
    pop r15
    pop r14
    pop r13
    pop rdi
    pop rsi
    pop r12
    pop rbp
.Lspent:
    ret
.Lname:
    test ebp,ebp
    jnz 1f
    say "CORE.ELF"
    ret
1:  cmp ebp,1
    jne 2f
    say "RULE.CAT"
    ret
2:  say "LOOM.CAT"
    ret

# RULE.CAT supplies the entry and the six columns. No firmware call uses
# a row until all of them have passed the bounds and destination checks.
build_plan:
    push rbx
    sub rsp,144
    lea rbx,[rip+plan]
    lea rax,[rip+files+2*65544]
    mov [rbx+944],rax
    mov qword ptr [rbx+952],book_end-book
    lea rcx,[rip+files]
    mov [rsp+48],rcx
    mov edx,elf_end-elf
    mov [rsp+56],rdx
    lea r8,[rip+files+65544]
    mov r9d,rule_end-rule
    call loom
    mov [rsp+128],rax
    cmp rax,1
    jne .LruleFail
    mov qword ptr [rsp+136],0
    mov qword ptr [rsp+128],10
    lea r15,[rip+loom_space]
    mov eax,[rip+.LoutJump]
    call find_record
    jnc .LplanEnd
    cmp dword ptr [rdx+32],-1
    jne .LplanEnd
    mov rax,[rdx+40]
    mov rax,[rax]
    mov [rbx],rax
    lea r14,[rip+cols_in]
    xor ebp,ebp
.LbindColumn:
    mov eax,[r14+rbp*4]
    call find_record
    jnc .LplanEnd
    mov eax,[rdx+32]
    test eax,eax
    jz .LplanEnd
    cmp eax,16
    ja .LplanEnd
    test ebp,ebp
    jnz .LsameRows
    mov [rbx+8],rax
.LsameRows:
    cmp [rbx+8],rax
    jne .LplanEnd
    mov rax,[rdx+40]
    mov [rsp+80+rbp*8],rax
    inc ebp
    cmp ebp,6
    jb .LbindColumn

    mov qword ptr [rsp+128],11
    mov qword ptr [rbx+16],-1
    mov qword ptr [rbx+32],-1
    lea r14,[rbx+48]
    xor ebp,ebp
.Lpreflight:
    xor ecx,ecx
.Ltranspose:
    mov rdx,[rsp+80+rcx*8]
    mov rax,[rdx+rbp*8]
    mov [r14+rcx*8+8],rax
    inc ecx
    cmp ecx,6
    jb .Ltranspose
    mov rdx,[rsp+56]
    sub rdx,[r14+16]
    jc .LplanEnd
    cmp rdx,[r14+24]
    jb .LplanEnd
    mov rax,[r14+32]
    cmp rax,[r14+24]
    jb .LplanEnd
    test rax,rax
    jz .LplanEnd
    mov rdx,[r14+40]
    test edx,4095
    jnz .LplanEnd
    sub rdx,rax
    jc .LplanEnd
    cmp rdx,4096
    jae .LplanEnd
    mov rcx,[r14+8]
    test ecx,4095
    jnz .LplanEnd
    mov rdx,rcx
    add rdx,[r14+40]
    jc .LplanEnd
    shr qword ptr [r14+40],12
    add rax,rcx
    cmp rcx,[rbx+32]
    jae .LminSet
    mov [rbx+32],rcx
.LminSet:
    cmp rax,[rbx+40]
    jbe .LmaxSet
    mov [rbx+40],rax
.LmaxSet:
    cmp qword ptr [r14+48],7
    ja .LplanEnd
    inc ebp
    add r14,56
    cmp rbp,[rbx+8]
    jb .Lpreflight
    cmp rbp,2
    jne .LplanEnd
    cmp qword ptr [rbx+96],5
    jne .LplanEnd
    cmp qword ptr [rbx+152],6
    jne .LplanEnd
    cmp qword ptr [rbx+128],0
    jne .LplanEnd
    cmp qword ptr [rbx+136],1552384
    jb .LplanEnd
    mov rax,[rbx]
    sub rax,[rbx+56]
    jc .LplanEnd
    cmp rax,[rbx+72]
    jae .LplanEnd
    mov [rip+entry_offset],rax
    mov rax,[rbx+88]
    shl rax,12
    add rax,[rbx+56]
    jc .LplanEnd
    cmp rax,[rbx+112]
    ja .LplanEnd
    mov qword ptr [rsp+128],12
    lea r14,[rbx+48]
    lea r13,[rip+ledger]
.Lallocate:
    mov ecx,1
    mov edx,2
    test byte ptr [r14+48],1
    jz 1f
    mov edx,1
1:  mov r8,[r14+40]
    mov eax,0xffffffff
    mov [r13],rax
    mov r9,r13
    call [r12+40]
    test rax,rax
    jnz .LplanEnd
    mov rax,[r14+40]
    mov [r13+8],rax
    mov rdi,[r13]
    mov [r14],rdi
    test edi,4095
    jnz .LplanEnd
    cmp rdi,0x100000
    jb .LplanEnd
    shl rax,12
    add rax,rdi
    jc .LplanEnd
    mov rdx,0x100000000
    cmp rax,rdx
    ja .LplanEnd
    cmp rdi,[rbx+16]
    jae 1f
    mov [rbx+16],rdi
1:  cmp rax,[rbx+24]
    jbe 2f
    mov [rbx+24],rax
2:  add r14,56
    add r13,16
    inc qword ptr [rsp+136]
    cmp qword ptr [rsp+136],2
    jb .Lallocate
    mov rax,[rbx+88]
    shl rax,12
    add rax,[rbx+48]
    cmp rax,[rbx+104]
    jbe .Ldisjoint
    mov rax,[rbx+144]
    shl rax,12
    add rax,[rbx+104]
    cmp rax,[rbx+48]
    ja .LplanEnd
.Ldisjoint:
    mov qword ptr [rsp+128],13
    lea r14,[rbx+48]
    lea r13,[rip+ledger]
    mov ebp,2
.Lcopy:
    mov rdi,[r14]
    cmp rdi,[r13]
    jne .LplanEnd
    mov rdx,[r14+40]
    cmp rdx,[r13+8]
    jne .LplanEnd
    shl rdx,12
    add rdx,rdi
.LphysHi:
    cld
    mov rsi,[rsp+48]
    add rsi,[r14+16]
    mov rcx,[r14+24]
    rep movsb
    mov rcx,rdx
    sub rcx,rdi
    xor eax,eax
    rep stosb
    mov rdi,[r14]
    mov rsi,[rsp+48]
    add rsi,[r14+16]
    mov rcx,[r14+24]
    test rcx,rcx
    jz .LcheckZeros
    repe cmpsb
    jne .LplanEnd
.LcheckZeros:
    mov rcx,rdx
    sub rcx,rdi
    jz .Lverified
    xor eax,eax
    repe scasb
    jne .LplanEnd
.Lverified:
    add r14,56
    add r13,16
    dec ebp
    jnz .Lcopy
    mov rax,[rip+entry_offset]
    add rax,[rbx+48]
    mov [rip+core_entry],rax
    mov qword ptr [rsp+128],0
    jmp .LplanEnd
.LruleFail:
    add qword ptr [rsp+128],16
.LplanEnd:
    mov rax,[rsp+128]
    add rsp,144
    pop rbx
    ret
release_plan:
    sub rsp,40
    lea r13,[rip+ledger+16]
    mov ebp,2
.Lpage:
    xor edx,edx
    xchg rdx,[r13+8]
    test rdx,rdx
    jz 1f
    mov rcx,[r13]
    call [r12+48]
    test rax,rax
    jz 1f
    call remember_error
    mov qword ptr [rip+trial_ok],0
    line "STOP FreePages failed."
1:  sub r13,16
    dec ebp
    jnz .Lpage
    mov qword ptr [rip+core_entry],0
    mov qword ptr [rip+live_use],0
    add rsp,40
    ret
.section .rdata,"a"
.LoutJump: .ascii "jump"
.bss
.balign 8
entry_offset: .quad 0
.global core_entry
core_entry: .quad 0
