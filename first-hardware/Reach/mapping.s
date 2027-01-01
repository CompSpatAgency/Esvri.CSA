.intel_syntax noprefix
.include "Reach/receipt.inc"
.bss
.balign 16
.global map_prefix,mark
map_key: .quad 0
version: .quad 0
map_size: .quad 0
map_prefix: .zero 16
descriptors: .zero 131056
root_pa: .quad 0
pa_mask: .quad 0
begin_fb: .quad 0
end_fb: .quad 0
targets: .zero 41*8
.text
.global check_map,check_core
check_map:
    sub rsp,40
    cmp qword ptr [r12+56],0
    je .Lmissing
    lea rcx,[rip+map_size]
    mov qword ptr [rcx],131056
    lea rdx,[rip+descriptors]
    lea r8,[rip+map_key]
    lea r9,[rip+map_prefix]
    lea rax,[rip+version]
    mov [rsp+32],rax
    call [r12+56]
    test rax,rax
    jnz .Lmissing
    cmp dword ptr [rip+version],1
    jne .Lform
    mov rcx,[rip+map_prefix]
    cmp rcx,40
    jb .Lform
    test cl,7
    jnz .Lform
    mov rax,[rip+map_size]
    cmp rax,131056
    ja .Lform
    xor edx,edx
    div rcx
    test rdx,rdx
    jnz .Lform
    test rax,rax
    jz .Lform
    cmp rax,256
    ja .Lform
    mov [rip+map_prefix+8],rax
    lea rsi,[rip+descriptors]
    mov r13,rax
.Ldesc:
    mov r8,[rsi+8]
    test r8d,4095
    jnz .Lform
    mov r9,[rsi+24]
    test r9,r9
    jz .Lform
    mov rax,r9
    shr rax,52
    jnz .Lform
    shl r9,12
    add r9,r8
    jc .Lform
    lea rdi,[rip+descriptors]
.Lprior:
    cmp rdi,rsi
    je .Lcontinue
    cmp [rdi+8],r9
    jae 1f
    mov rax,[rdi+24]
    shl rax,12
    add rax,[rdi+8]
    cmp rax,r8
    ja .Lform
1:  add rdi,rcx
    jmp .Lprior
.Lcontinue:
    add rsi,rcx
    dec r13
    jnz .Ldesc
    lea rdi,[rip+plan+48]
    mov r13d,1
.Lowned:
    mov r8,[rdi]
    mov r9,[rdi+40]
    shl r9,12
    add r9,r8
    call covering
    jnc .Lown
    cmp [rsi],r13d
    jne .Lown
    mov rax,[rsi+32]
    test rax,rax
    js .Lown
    test eax,8
    jz .Lown
    test eax,0x2000
    jnz .Lown
    add rdi,56
    inc r13d
    cmp r13d,3
    jb .Lowned
    mov ax,cs
    test al,3
    jnz .Lcpl
    mov rax,cr4
    test eax,(1<<12)|(1<<17)
    jnz .Lcpu
    mov eax,0x80000000
    cpuid
    lea rbx,[rip+receipt]
    cmp eax,0x80000008
    jb .Lcpu
    mov eax,0x80000008
    cpuid
    lea rbx,[rip+receipt]
    movzx ecx,al
    cmp ecx,32
    jb .Lcpu
    cmp ecx,52
    ja .Lcpu
    mov rax,1
    shl rax,cl
    sub rax,4096
    mov [rip+pa_mask],rax
    mov rax,cr3
    mov [rip+root_pa],rax
    lea rdi,[rip+plan+48]
    mov r13d,1
    mov rbp,[rdi]
    mov r14,[rdi+40]
.Lcode:
    call translated
    jnc .Lexec
    add rbp,4096
    dec r14
    jnz .Lcode
    xor eax,eax
    jmp .Ldone
.Lmissing:
    call remember_error
    mov eax,1
    jmp .Ldone
.Lform:
    mov eax,2
    jmp .Ldone
.Lown:
    mov eax,3
    jmp .Ldone
.Lcpl:
    mov eax,4
    jmp .Ldone
.Lcpu:
    mov eax,5
    jmp .Ldone
.Lexec:
    mov eax,6
.Ldone:
    add rsp,40
    ret

# R8 through R9 exclusive must fit a single descriptor.
covering:
    lea rsi,[rip+descriptors]
    mov rcx,[rip+map_prefix+8]
1:  cmp r8,[rsi+8]
    jb 2f
    mov rax,[rsi+24]
    shl rax,12
    add rax,[rsi+8]
    cmp rax,r9
    jae 3f
2:  add rsi,[rip+map_prefix]
    dec rcx
    jnz 1b
    clc
    ret
3:  stc
    ret

# RBP is a page base. R13=1 needs execute, 2 needs write.
# Firmware table pages are read through its identity mapping.
translated:
    mov rax,[rip+root_pa]
    mov r11,0x000ffffffffff000
    mov rdx,[rip+pa_mask]
    not rdx
    and r11,rdx
    mov r10d,39
.Lwalk:
    test rax,r11
    jnz .Lunsafe
    mov r8,rax
    and r8,[rip+pa_mask]
    jz .Lunsafe
    lea r9,[r8+4096]
    call covering
    jnc .Lunsafe
    mov eax,[rsi]
    sub eax,1
    cmp eax,6
    ja .Lunsafe
    test dword ptr [rsi+32],0x2000
    jnz .Lunsafe
    mov ecx,r10d
    mov rax,rbp
    shr rax,cl
    and eax,511
    mov rax,[r8+rax*8]
    test rax,r11
    jnz .Lunsafe
    test al,1
    jz .Lunsafe
    cmp r13d,1
    jne .Lwrite
    test rax,rax
    js .Lunsafe
    jmp .Lleaf
.Lwrite:
    test al,2
    jz .Lunsafe
.Lleaf:
    cmp cl,12
    je .Lfound
    test al,128
    jz .Ldown
    cmp cl,39
    je .Lunsafe
    mov rdx,1
    shl rdx,cl
    sub rdx,8192
    test rax,rdx
    jnz .Lunsafe
    jmp .Lfound
.Ldown:
    sub r10d,9
    jmp .Lwalk
.Lfound:
    and rax,[rip+pa_mask]
    mov rdx,-1
    shl rdx,cl
    and rax,rdx
    and rdx,rbp
    cmp rax,rdx
    jne .Lunsafe
    stc
    ret
.Lunsafe:
    clc
    ret

mark:
    mov eax,2
    xchg [rip+phase],rax
    cmp rax,1
    jne .Lunsafe
    mov rax,[rip+active]
    test rax,rax
    jz .Lunsafe
    cmp rax,[rip+issued]
    jne .Lunsafe
    cmp rax,[rbx+OBSERVED]
    jne .Lunsafe
    cmp qword ptr [rip+marks],0
    jne .Lunsafe
check_grant:
    mov rax,[rip+marks]
    test rax,rax
    je 1f
    cmp rax,984
    jne .Lunsafe
1:  lea r15,[rip+observed]
    lea rdi,[rip+grant]
    cmp qword ptr [rdi],0
    jne .Lunsafe
    mov rax,[rdi+8]
    cmp rax,3
    jne .Lunsafe
    cmp [r15+16],rax
    jne .Lunsafe
    cmp [r15+24],rax
    jne .Lunsafe
    mov rax,[r15]
    cmp rax,[r15+8]
    jne .Lunsafe
    cmp qword ptr [r15+136],0
    jne .Lunsafe
    cmp qword ptr [r15+304],6
    jne .Lunsafe
    cmp qword ptr [r15+312],2
    jne .Lunsafe
    cmp qword ptr [r15+320],1
    jne .Lunsafe
    mov eax,[r15+100]
    and eax,0xf00
    cmp eax,0x400
    jne .Lunsafe
    cmp dword ptr [r15+76],1
    jne .Lunsafe
    mov eax,[r15+68]
    cmp eax,24
    jb .Lunsafe
    cmp eax,1920
    ja .Lunsafe
    mov edx,[r15+72]
    cmp edx,57
    jb .Lunsafe
    cmp edx,1200
    ja .Lunsafe
    mov ecx,[r15+96]
    cmp ecx,eax
    jb .Lunsafe
    cmp ecx,4096
    ja .Lunsafe
    shl rcx,2
    cmp [rdi+32],rcx
    jne .Lunsafe
    imul rdx,rcx
    mov rax,[rdi+24]
    cmp rax,[r15+40]
    jne .Lunsafe
    cmp rax,rdx
    jb .Lunsafe
    mov rcx,[rdi+16]
    cmp rcx,[r15+32]
    jne .Lunsafe
    cmp rcx,0x100000
    jb .Lunsafe
    test ecx,4095
    jnz .Lunsafe
    add rax,rcx
    jc .Lunsafe
    mov r8,rax
    shr r8,47
    jnz .Lunsafe
    mov [rip+begin_fb],rcx
    add rdx,rcx
    mov [rip+end_fb],rdx
    mov r8d,0xfef00000
    cmp rcx,r8
    jae 1f
    mov r8d,0xfec00000
    cmp rax,r8
    ja .Lunsafe
1:  lea rsi,[rip+descriptors]
    mov rcx,[rip+map_prefix+8]
.Lconflict:
    mov rax,[rsi+8]
    cmp rax,[rip+end_fb]
    jae 2f
    mov rdx,[rsi+24]
    shl rdx,12
    add rdx,rax
    cmp rdx,[rip+begin_fb]
    jbe 2f
    cmp dword ptr [rsi],11
    jne .Lunsafe
    mov rax,[rsi+32]
    test rax,rax
    js .Lunsafe
    test eax,0x23000
    jnz .Lunsafe
2:  add rsi,[rip+map_prefix]
    dec rcx
    jnz .Lconflict
    mov rbp,[rip+begin_fb]
    mov r13d,2
.Lpages:
    call translated
    jnc .Lunsafe
    add rbp,4096
    cmp rbp,[rip+end_fb]
    jb .Lpages
    mov rax,cr3
    cmp [rip+root_pa],rax
    jne .Lunsafe
    cmp qword ptr [rip+marks],984
    jne 1f
    stc
    ret
1:  lea rdi,[rip+targets]
    xor ecx,ecx
.Ltarget:
    lea eax,[rcx+16]
    cmp ecx,40
    jb 1f
    mov eax,[r15+72]
    dec eax
1:  imul rax,[rip+grant+32]
    mov edx,[r15+68]
    sub edx,24
    lea rax,[rax+rdx*4]
    add rax,[rip+grant+16]
    jc .Lunsafe
    stosq
    add rax,96
    jc .Lunsafe
    cmp rax,[rip+end_fb]
    ja .Lunsafe
    inc ecx
    cmp ecx,41
    jb .Ltarget
    lea rsi,[rip+targets]
    lea r8,[rip+masks]
    xor ecx,ecx
.Lband:
    lodsq
    mov rdi,rax
    mov eax,ecx
    shr eax,3
    movzx r9d,byte ptr [r8+rax]
    xor edx,edx
.Lpixel:
    mov eax,edx
    shr eax,3
    mov r10d,2
    sub r10d,eax
    bt r9d,r10d
    mov eax,0xff
    jnc 1f
    mov eax,0xff0000
1:  stosd
    inc edx
    cmp edx,24

    jb .Lpixel
    add qword ptr [rip+marks],24
    inc ecx
    cmp ecx,40
    jb .Lband
    mov rdi,[rsi]
    mov ecx,12
    mov eax,0xff0000
    rep stosd
    mov ecx,12
    mov eax,0xff
    rep stosd
    sfence
    add qword ptr [rip+marks],24
    mov qword ptr [rip+phase],3
    stc
    ret

check_core:
    sub rsp,40
    lea rcx,[rip+plan]
    lea rdx,[rip+map_prefix]
    xor r8d,r8d
    cmp qword ptr [rip+verified],1
    jne 1f
    lea r8,[rip+observed]
1:  call [rip+core_entry]
    mov [rip+receiver],rdx
    mov [rip+flight],rax
    mov ebp,eax
    say "Core preflight="
    mov eax,ebp
    call hex8
    call next_line
    test ebp,ebp
    jnz .Lstop
    call ready_notice
    jnc .LnoticeFail
    call observe_keyboard
    call refresh
    jnc .LnoticeFail
    call attempt_exit
.LnoticeFail:
    line "STOP transfer refused. Boot Services active." 
    jmp .Lend
.Lstop:
    cmp ebp,13
    ja 1f
    lea rdx,[rip+core_codes]
    call explain
1:
    line "STOP before exit. Returning to firmware."
.Lend:
    add rsp,40
    ret

.section .rdata,"a"
core_codes:
    .asciz "Load plan or entry"
    .asciz "Missing section in LOOM.CAT"
    .asciz "CPL or processor features"
    .asciz "NX or physical address width"
    .asciz "CR0, CR4 or long mode"
    .asciz "BSP local APIC mode or base"
    .asciz "PAT entry 3 must be uncached"
    .asciz "Handoff rejected this map"
    .asciz "No ledger range or clock plan"
    .asciz "Initial mappings or guards"
    .asciz "No permitted panel or range"
    .asciz "Screen or world memory refused"
    .asciz "World or display page tables"
map_codes:
    .asciz "GetMemoryMap unavailable"
    .asciz "Descriptor shape, overlap or count"
    .asciz "Core allocation ownership"
    .asciz "CPU privilege level"
    .asciz "Paging mode or address width"
    .asciz "Cannot prove Core execute access"
.text
.global explain_map,explain
explain_map:
    lea rdx,[rip+map_codes]
    cmp ebp,6
    ja 3f
explain:
    mov ecx,ebp
    test ecx,ecx
    jz 3f
    dec ecx
    jz 2f
1:  inc rdx
    cmp byte ptr [rdx-1],0
    jne 1b
    dec ecx
    jnz 1b
2:  call words
    jmp next_line
3:  ret

.section .rdata,"a"
transfer_rule: .incbin "Reach/Transfer.esvri"
transfer_end:
# Each group lists the producer followed by its two resolved inputs.
transfer_roles:
    .ascii "born00000008this00080008done00160008okay00240008"
    .ascii "used00320008pane00400008exit00480008code00560008"
    .ascii "livebornthisdrawdone0984passokay0001sameusedpane"
    .ascii "currpane0003pathsamecurrfreeexit0002goodcode0000"
    .ascii "authlivepathlastdrawpassopenfreegoodhaveauthlastbackhaveopen"
    .long 0
transfer_ops: .byte 7,7,7,7,7,7,7,7,4,4,4,4,4,5,3,4,5,5,5,5,5
.bss
.balign 8
receiver: .quad 0
flight: .quad 0
attempts: .quad 0
evidence: .zero 64
.text
attempt_exit:
    sub rsp,40
    mov qword ptr [rip+attempts],0
    cmp qword ptr [rbx+ERROR],0
    jne .Ldecline
    cmp dword ptr [r12+12],240
    jb .Ldecline
    cmp qword ptr [r12+232],0
    je .Ldecline
.Lattempt:
    mov rax,[rip+receiver]
    sub rax,[rip+plan+48]
    jc .Ldecline
    cmp rax,[rip+plan+72]
    jae .Ldecline
    cmp rax,8192
    jb .Ldecline
    mov rcx,[rip+core_entry]
    mov rdx,rcx
    sub rdx,[rip+plan+48]
    jc .Ldecline
    cmp rdx,8192
    jb .Ldecline
    cmp rdx,[rip+plan+72]
    jae .Ldecline
    add rdx,[rcx-8]
    jc .Ldecline
    cmp rax,rdx
    jne .Ldecline
    cmp qword ptr [rip+phase],3
    jne .Ldecline
    mov rax,[rip+active]
    test rax,rax
    jz .Ldecline
    cmp [rbx+OBSERVED],rax
    jne .Ldecline
    lea rdi,[rip+evidence]
    mov [rdi+8],rax
    mov rax,[rip+issued]
    mov [rdi],rax
    mov rax,[rip+marks]
    mov [rdi+16],rax
    mov rax,[rip+verified]
    mov [rdi+24],rax
    mov rax,[rip+grant+8]
    mov [rdi+32],rax
    mov rax,[rip+observed+16]
    mov [rdi+40],rax
    mov rax,[rip+attempts]
    mov [rdi+48],rax
    mov rax,[rip+flight]
    mov [rdi+56],rax
    mov rcx,rdi
    mov edx,64
    lea r8,[rip+transfer_rule]
    mov r9d,transfer_end-transfer_rule
    call loom
    cmp rax,1
    jne .Ldecline
    lea rsi,[rip+transfer_roles]
    lea r15,[rip+loom_space]
    call check_roles
    jnc .Ldecline
    lea rsi,[rip+transfer_roles]
    lea rdi,[rip+transfer_ops]
1:  lodsd
    test eax,eax
    jz 2f
    call find_record
    jnc .Ldecline
    movzx eax,byte ptr [rdi]
    cmp [rdx+4],eax
    jne .Ldecline
    inc rdi
    add rsi,8
    jmp 1b
2:
    mov rcx,[rip+image_saved]
    mov rdx,[rip+map_key]
    inc qword ptr [rip+attempts]
    call [r12+232]
    test rax,rax
    jz .Ltakeover
    mov rdx,0x8000000000000002
    cmp rax,rdx
    jne .Lhalt
    cmp qword ptr [rip+attempts],1
    jne .Lhalt
    call refresh
    jnc .Lhalt
    jmp .Lattempt
.Ldecline:
    cmp qword ptr [rip+attempts],0
    jne .Lhalt
    add rsp,40
    ret
.Lhalt:
    cli
    hlt
    jmp .Lhalt
.Ltakeover:
    cli
    cld
    mov r15,[rip+plan+104]
    lea r14,[r15+409600]
    mov rax,[rip+attempts]
    mov [r14+192],rax
    mov rax,[rip+receiver]
    mov qword ptr [rip+phase],0
    mov qword ptr [rip+issued],0
    mov qword ptr [rip+active],0
    mov qword ptr [rip+image_saved],0
    mov qword ptr [rip+system_table_saved],0
    mov qword ptr [rip+map_key],0
    jmp rax
.include "Reach/board.inc"
.include "Reach/keyboard.inc"

# Initial and stale-key plans go through the same checks. The retry
# cannot reach ConOut, probe protocols, allocate or draw a second mark.
.text
refresh:
    sub rsp,40
    call check_map
    test eax,eax
    jnz .LrefreshFail
    cmp qword ptr [rip+marks],984
    jne .LrefreshFail
    call check_grant
    jnc .LrefreshFail
    mov rdi,[rip+plan+104]
    mov ecx,379*512
    xor eax,eax
    rep stosq
    cmp qword ptr [rip+attempts],0
    jne 1f
    call observe_board
    lea rsi,[rip+key_path]
    lea rdi,[r13+16]
    mov ecx,5
    rep movsq
    mov rax,[rip+active]
    stosq
    lea rdi,[r13+3584]
    mov ecx,16
    rep movsq
    jmp 2f
1:  mov rax,[rip+plan+104]
    mov qword ptr [rax+409600+221184+8],6
2:  lea rcx,[rip+plan]
    lea rdx,[rip+map_prefix]
    lea r8,[rip+observed]
    call [rip+core_entry]
    test rax,rax
    jnz .LrefreshFail
    cmp rdx,[rip+receiver]
    jne .LrefreshFail
    add rsp,40
    stc
    ret
.LrefreshFail:
    add rsp,40
    clc
    ret
