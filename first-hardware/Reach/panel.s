.intel_syntax noprefix
.include "Reach/receipt.inc"
.equ CAP,1168
.bss
.balign 16
.global observed,grant,marks,samples,history
history: .zero CAP
samples: .zero CAP
observed: .zero CAP
confirm: .zero CAP
grant: .zero 40
marks: .quad 0
issued: .quad 0
phase: .quad 0
verified: .quad 0
candidate: .quad 0
reason: .long 0
inventory: .zero 32
test_rule: .zero 1942
.balign 8
.section .rdata,"a"
.balign 8
gop: .quad 0x4a3823dc9042a9de,0x6a5180d0de7afb96
active_edid: .quad 0x44ec9f36bd8c1056,0x8679817f33a6a892
path: .quad 0x11d26d3f09576e91,0x3b7269c9a000398e
.global selection,use_rule
selection: .incbin "Reach/Select.esvri"
selection_end:
use_rule: .incbin "Reach/Use.esvri"
use_end:
.if (use_end-use_rule)!=1942 || (selection_end-selection)!=192
.error "Display record size changed"
.endif
selection_roles: .ascii "hitAhereownApickhereownB"
    .long 0
use_roles: .ascii "wantpane0000panesrcAsrcBtiedrefswantusedrefstakebaselowstakespanlenstakeskipincstake"
    .long 0
s_names: .ascii "pickhitAhitsback"
u_names: .ascii "slotusedbasespanskip"
masks: .byte 2,6,2,2,7
mark_title: .asciz "ESVRI 06-R5 K1   ATTEMPT 1   Files verified. Checking handoff."
.text
.global phase,verified,issued,masks
.global panel
panel:
    sub rsp,40
    xor eax,eax
    mov [rip+marks],rax
    mov [rip+phase],rax
    mov [rip+verified],rax
    mov [rip+issued],rax
    lea rdx,[rip+mark_title]
    call output
    test rax,rax
    jnz .Ltext
    lea r13,[rip+history]
    call capture
    jnc .Lunknown
    mov qword ptr [r13+16],1
    lea r13,[rip+samples]
    call capture
    jnc .Lunknown
    lea rsi,[rip+history]
    call unchanged
    jne .Lchanged
    mov qword ptr [r13+16],2
    mov qword ptr [r13+24],2
    call select_one
    jnc .Lselect
    mov qword ptr [r13+296],1
    call ordinary
    jnc .Lrule
    # Comparisons have no entry to the writer. Check all five empty columns.
    lea rdi,[rip+test_rule]
    lea rsi,[rip+use_rule]
    mov ecx,1942
    rep movsb
    mov dword ptr [rip+test_rule+585],0x30303030
    call withdrawn
    jnc .Lchecks
    mov dword ptr [rip+test_rule+585],0x74736170
    call withdrawn
    jnc .Lchecks
    mov dword ptr [rip+test_rule+585],0x656e6170
    mov byte ptr [rip+test_rule+556],35
    lea r8,[rip+test_rule]
    call use
    cmp eax,4
    jne .Lchecks
    line "Use current=1 withdrawn=0 past=0 missing=04"
    lea r13,[rip+observed]
    call capture
    jnc .Lunknown
    lea rsi,[rip+samples]
    call unchanged
    jne .Lchanged
    mov qword ptr [r13+16],3
    mov qword ptr [r13+24],3
    call select_one
    jnc .Lselect
    mov qword ptr [r13+296],2
    call ordinary
    jnc .Lrule
    mov rax,[rip+active]
    mov [rip+issued],rax
    mov qword ptr [rip+phase],1
    lea r13,[rip+confirm]
    call capture
    jnc .Lunknown
    lea rsi,[rip+observed]
    call unchanged
    jne .Lchanged
    jmp .Lmap
.Ltext:
    call remember_error
    jmp .Lreturn
.Lunknown:
    say "PANEL UNKNOWN. Capture step="
    mov eax,[rip+reason]
    call hex8
    call next_line
    mov ebp,[rip+reason]
    lea rdx,[rip+panel_codes]
    call explain
    cmp dword ptr [rip+reason],3
    jb .Lnone
    say "GOP count="
    mov eax,[rip+inventory]
    shr eax,3
    call hex8
    say " ADR="
    mov eax,[r13+100]
    call hex32
    call next_line
    jmp .Lnone
.Lchanged:
    line "STOP panel changed during capture."
    jmp .Lnone
.Lselect:
    line "STOP console selection absent or ambiguous."
    jmp .Lnone
.Lchecks:
    line "STOP display comparison failed."
    jmp .Lnone
.Lrule:
    line "STOP display use refused. No stores."
.Lnone:
    mov qword ptr [rip+issued],0
    mov qword ptr [rip+phase],0
.Lmap:
    say "Panel width="
    mov eax,[r13+68]
    call hex32
    say " height="
    mov eax,[r13+72]
    call hex32
    say " pitch="
    mov eax,[r13+96]
    call hex32
    call next_line
    say "Base="
    mov rax,[r13+32]
    call hex64
    say " bytes="
    mov rax,[r13+40]
    call hex64
    call next_line
    call check_map
    test eax,eax
    jnz .LmapFail
    cmp qword ptr [rip+phase],1
    jne .Lcore
    call mark
    jnc .Lexpired
    line "Mark 1 complete. Red on blue. 984 pixels."
    mov qword ptr [rip+verified],1
    jmp .Lcore
.Lexpired:
    line "STOP mark refused or expired."
.Lcore:
    call check_core
    cmp qword ptr [rip+marks],0
    je .Lreturn
    call hold
    test rax,rax
    jnz .Ltext
    jmp .Lreturn
.LmapFail:
    mov ebp,eax
    say "STOP map check="
    mov eax,ebp
    call hex8
    call next_line
    call explain_map
    line "Core preflight withheld."
.Lreturn:
    mov qword ptr [rip+phase],0
    mov qword ptr [rip+issued],0
    mov qword ptr [rip+verified],0
    add rsp,40
    ret

# A single provider, or a console alias with the identical live mode.
# Reject composite paths and incomplete or competing physical outputs.
capture:
    sub rsp,56
    mov rdi,r13
    mov ecx,CAP/8
    xor eax,eax
    rep stosq
    mov dword ptr [rip+reason],1
    mov rax,[rip+system_table_saved]
    mov r14,[rax+56]
    test r14,r14
    jz .Lbad
    mov [r13],r14
    mov [r13+8],r14
    mov rcx,r14
    lea rdx,[rip+gop]
    lea r8,[r13+112]
    call [r12+152]
    test rax,rax
    jnz .Lbad
    mov rsi,[r13+112]
    test rsi,rsi
    jz .Lbad
    mov dword ptr [rip+reason],2
    mov rsi,[rsi+24]
    test rsi,rsi
    jz .Lbad
    mov [r13+120],rsi
    mov rax,[rsi+24]
    mov [r13+32],rax
    mov rax,[rsi+32]
    mov [r13+40],rax
    mov rax,[rsi]
    cmp [rsi+4],eax
    jae .Lbad
    mov [r13+48],rax
    mov rax,[rsi+16]
    cmp rax,36
    jb .Lbad
    mov [r13+56],rax
    mov rsi,[rsi+8]
    test rsi,rsi
    jz .Lbad
    mov [r13+128],rsi
    cmp dword ptr [rsi],0
    jne .Lbad
    lea rdi,[r13+64]
    mov ecx,36
    rep movsb
    mov dword ptr [rip+reason],3
    cmp dword ptr [r12+12],184
    jb .Lbad
    cmp qword ptr [r12+176],0
    je .Lbad
    mov ecx,2
    lea rdx,[rip+gop]
    xor r8d,r8d
    lea r9,[rip+inventory]
    mov qword ptr [r9],16
    lea rax,[r9+8]
    mov [rsp+32],rax
    call [r12+176]
    test rax,rax
    jnz .Lbad
    mov rax,[rip+inventory]
    mov [r13+328],rax
    mov r15,[rip+inventory+8]
    cmp rax,8
    jne .Lpair
    cmp r14,r15
    jne .Lbad
    jmp .Lphysical
.Lpair:
    cmp rax,16
    jne .Lbad
    mov rax,[rip+inventory+16]
    cmp r14,r15
    jne 1f
    mov r15,rax
    jmp 2f
1:  cmp r14,rax
    jne .Lbad
2:  cmp r15,r14
    je .Lbad
    test r15,r15
    jz .Lbad
    mov dword ptr [rip+reason],4
    # Only the standard pathless console splitter may stand in for this GOP.
    mov rcx,r14
    lea rdx,[rip+path]
    lea r8,[r13+336]
    call [r12+152]
    mov rdx,0x8000000000000003
    cmp rax,rdx
    jne .Lbad
    mov rcx,r15
    lea rdx,[rip+gop]
    lea r8,[r13+344]
    call [r12+152]
    test rax,rax
    jnz .Lbad
    mov rax,[r13+344]
    test rax,rax
    jz .Lbad
    mov rsi,[rax+24]
    test rsi,rsi
    jz .Lbad
    mov [r13+352],rsi
    mov rax,[rsi+24]
    cmp rax,[r13+32]
    jne .Lbad
    mov rax,[rsi+32]
    cmp rax,[r13+40]
    jne .Lbad
    mov rax,[rsi]
    cmp [rsi+4],eax
    jae .Lbad
    mov [r13+360],rax
    cmp qword ptr [rsi+16],36
    jb .Lbad
    mov rsi,[rsi+8]
    test rsi,rsi
    jz .Lbad
    mov [r13+368],rsi
    lea rdi,[r13+64]
    mov ecx,36
    repe cmpsb
    jne .Lbad
.Lphysical:
    mov [r13+104],r15
    mov dword ptr [rip+reason],5
    mov rcx,r15
    lea rdx,[rip+path]
    lea r8,[r13+376]
    call [r12+152]
    test rax,rax
    jnz .Lbad
    mov rsi,[r13+376]
    test rsi,rsi
    jz .Lbad
    mov dword ptr [rip+reason],6
    lea rdi,[r13+400]
    lea rax,[rsi+256]
    cmp rax,rsi
    jbe .Lbad
    cmp dword ptr [rsi],0x000c0102
    jne .Lbad
    mov ecx,12
    rep movsb
    mov ebp,0
.Lpci:
    cmp ebp,16
    jae .Lbad
    cmp dword ptr [rsi],0x00060101
    jne .Ladr
    inc ebp
    mov ecx,6
    rep movsb
    jmp .Lpci
.Ladr:
    test ebp,ebp
    jz .Lbad
    cmp dword ptr [rsi],0x00080501
    jne 1f
    mov ecx,8
    rep movsb
1:  cmp dword ptr [rsi],0x00080302
    jne .Lbad
    mov eax,[rsi+4]
    mov [r13+100],eax
    and eax,0xffe20000
    cmp eax,0x80000000
    jne .Lbad
    cmp dword ptr [rsi+8],0x0004ff7f
    jne .Lbad
    mov ecx,12
    rep movsb
    mov dword ptr [rip+reason],7
    mov rcx,r15
    lea rdx,[rip+active_edid]
    lea r8,[r13+384]
    call [r12+152]
    test rax,rax
    jnz .Lbad
    mov rax,[r13+384]
    test rax,rax
    jz .Lbad
    mov dword ptr [rip+reason],8
    mov rsi,[rax+8]
    test rsi,rsi
    jz .Lbad
    mov [r13+392],rsi
    mov edx,[rax]
    cmp edx,128
    jb .Lbad
    cmp edx,512
    ja .Lbad
    mov rax,0x00ffffffffffff00
    cmp [rsi],rax
    jne .Lbad
    cmp byte ptr [rsi+18],1
    jne .Lbad
    test byte ptr [rsi+20],128
    jz .Lbad
    movzx eax,byte ptr [rsi+126]
    inc eax
    shl eax,7
    cmp eax,edx
    jne .Lbad
    lea rdi,[r13+656]
.Lblock:
    mov ecx,128
    xor eax,eax
1:  add al,[rsi]
    movsb
    loop 1b
    test al,al
    jnz .Lbad
    sub edx,128
    jnz .Lblock
    stc
    jmp .Lout
.Lbad:
    clc
.Lout:
    lea rsp,[rsp+56]
    ret

unchanged:
    mov rdi,r13
    mov ecx,16
    repe cmpsb
    jne 1f
    add rsi,16
    add rdi,16
    mov ecx,232
    repe cmpsb
    jne 1f
    add rsi,64
    add rdi,64
    mov ecx,CAP-328
    repe cmpsb
1:  ret

select_one:
    mov rcx,r13
    mov edx,264
    lea r15,[rip+loom_space]
    lea r8,[rip+selection]
    mov r9d,192
    call loom
    cmp eax,1
    jne .Lfail
    lea rsi,[rip+selection_roles]
    call check_roles
    jnc .Lfail
    lea rsi,[rip+s_names]
    lea rdi,[r13+264]
    xor ebp,ebp
.Lscalars:
    lodsd
    call find_record
    jnc .Lfail
    cmp dword ptr [rdx+32],-1
    jne .Lfail
    mov rdx,[rdx+40]
    mov rax,[rdx]
    stosq
    inc ebp
    cmp ebp,4
    jb .Lscalars
    cmp qword ptr [r13+264],0
    jne .Lfail
    cmp qword ptr [r13+272],1
    jne .Lfail
    cmp qword ptr [r13+280],1
    jne .Lfail
    mov qword ptr [r13+304],6
    mov qword ptr [r13+312],2
    mov qword ptr [r13+320],1
    stc
    ret
ordinary:
    lea r8,[rip+use_rule]
    call use
    cmp rax,1
    jne .Lfail
    lea rsi,[rip+use_roles]
    call check_roles
    jnc .Lfail
    mov ebp,1
    jmp .Lcolumns
withdrawn:
    lea r8,[rip+test_rule]
    call use
    test rax,rax
    jnz .Lfail
    xor ebp,ebp
.Lcolumns:
    lea rsi,[rip+u_names]
    lea rdi,[rip+grant]
    mov r14d,5
1:  lodsd
    call find_record
    jnc .Lfail
    cmp [rdx+32],ebp
    jne .Lfail
    xor eax,eax
    test ebp,ebp
    jz 2f
    mov rdx,[rdx+40]
    mov rax,[rdx]
2:  stosq
    dec r14d
    jnz 1b
    stc
    ret
.Lfail:
    clc
    ret
use:
    mov rcx,r13
    mov edx,328
    mov r9d,1942
    call loom
    lea r15,[rip+loom_space]
    ret
.section .rdata,"a"
panel_codes:
    .asciz "No GOP on ConsoleOutHandle"
    .asciz "Invalid live mode"
    .asciz "GOP inventory incomplete or ambiguous"
    .asciz "Two outputs or console alias differs"
    .asciz "Physical output has no device path"
    .asciz "Need one ACPI display address"
    .asciz "Active EDID unavailable"
    .asciz "Active EDID failed validation"

.section .rdata,"a"
ready_line: .asciz "06-R5 K1  Mark 1 complete. Core preflight=00. Checking final map."
.text
.global ready_notice
ready_notice:
    sub rsp,40
    lea rdx,[rip+ready_line]
    call output
    test rax,rax
    jnz 1f
    call hold
    test rax,rax
    jnz 1f
    cmp qword ptr [rbx+ERROR],0
    jne 1f
    lea r13,[rip+confirm]
    call capture
    jnc 1f
    lea rsi,[rip+observed]
    call unchanged
    jne 1f
    add rsp,40
    stc
    ret
1:  add rsp,40
    clc
    ret
