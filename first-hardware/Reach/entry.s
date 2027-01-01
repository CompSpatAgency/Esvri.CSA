.intel_syntax noprefix
.include "Reach/receipt.inc"

.bss
.balign 16
.global receipt,launch,active
receipt:
    .zero TOTAL
launch:
    .quad 0
active:
    .quad 0

.text
.global reach
.extern catena_load
reach:
    push rbx
    push rdi
    push r12
    push r13
    sub rsp,56
    mov r12,rcx
    mov r13,rdx
    cld
    cmp qword ptr [rip+active],0
    jne .Lbusy
    cmp qword ptr [rip+launch],-1
    je .Lbusy
    inc qword ptr [rip+launch]
    mov rax,[rip+launch]
    mov [rip+active],rax
    mov [rip+system_table_saved],r13
    mov [rip+image_saved],r12
    lea rbx,[rip+receipt]
    mov rdi,rbx
    xor eax,eax
    mov ecx,TOTAL/8
    rep stosq
    mov rax,[rip+active]
    mov [rbx+OBSERVED],rax
    mov qword ptr [rbx+ANSWER],-1

    test r13,r13
    jz bad_table
    movabs rax,0x5453595320494249
    cmp [r13],rax
    jne bad_table
    cmp dword ptr [r13+12],72
    jb bad_table
    mov rcx,[r13+64]
    test rcx,rcx
    jz no_text
    cmp qword ptr [rcx+8],0
    je no_text
    mov [rbx+CONSOLE],rcx
    lea rdx,[rip+title]
    call output
    test rax,rax
    jnz text_failed

    mov rcx,r12
    mov rdx,r13
    mov r8,rbx
    call catena_load
    call present
    test rax,rax
    jnz text_failed
    jmp status

bad_table:
    movabs rax,0x8000000000000002
    jmp restore
no_text:
    movabs rax,0x8000000000000003
    jmp restore
text_failed:
    call remember_error
    jmp .Labort
status:
    cmp qword ptr [rip+trial_ok],1
    jne .Labort
    cmp qword ptr [rbx+OUTCOME],2
    jne .Labort
    mov rax,[rbx+ERROR]
    jmp restore
.Labort:
    mov rax,[rbx+ERROR]
    test rax,rax
    jnz restore
    movabs rax,0x8000000000000015
restore:
    mov qword ptr [rip+active],0
    jmp .Lrestore
.Lbusy:
    movabs rax,0x8000000000000015
.Lrestore:
    cld
    add rsp,56
    pop r13
    pop r12
    pop rdi
    pop rbx
    ret

.global remember_error
remember_error:
    test rax,rax
    jns .Ldone
    cmp qword ptr [rbx+ERROR],0
    jne .Ldone
    mov [rbx+ERROR],rax
.Ldone:
    ret

# Each page fits the 80 by 25 text mode even if the cursor starts on the last row.
present:
    push rsi
    push rdi
    sub rsp,40
    xor esi,esi
    mov edi,PER_PAGE
row_loop:
    cmp esi,[rbx+ROW]
    jae final_page
    cmp esi,edi
    je turn_page
    imul edx,esi,WIDTH
    lea rdx,[rbx+rdx+LINES]
    call output
    test rax,rax
    jnz .Lend
    inc esi
    jmp row_loop
turn_page:
    lea rdx,[rip+more]
    call output
    test rax,rax
    jnz .Lend
    call hold
    test rax,rax
    jnz .Lend
    lea rdx,[rip+second]
    call output
    test rax,rax
    jnz .Lend
    mov edi,CAPACITY
    jmp row_loop
final_page:
    cmp dword ptr [rbx+CLIPPED],0
    je .Ldelay
    lea rdx,[rip+clipped]
    call output
    test rax,rax
    jnz .Lend
.Ldelay:
    cmp qword ptr [rbx+STALL],0
    jne .Llast
    lea rdx,[rip+no_wait]
    call output
    test rax,rax
    jnz .Lend
.Llast:
    lea rdx,[rip+denied]
    cmp qword ptr [rbx+OUTCOME],0
    je .Lshow
    lea rdx,[rip+failed]
    cmp qword ptr [rbx+OUTCOME],2
    jne .Lshow
    lea rdx,[rip+returned]
.Lshow:
    call output
    test rax,rax
    jnz .Lend
    call hold
.Lend:
    add rsp,40
    pop rdi
    pop rsi
    ret

.global hold,output
hold:
    sub rsp,40
    xor eax,eax
    cmp qword ptr [rbx+STALL],0
    je .Lheld
    mov ecx,5000000
    call [rbx+STALL]
    test rax,rax
    jz .Lheld
    call remember_error
    mov qword ptr [rbx+STALL],0
    lea rdx,[rip+stall_failed]
    call output
.Lheld:
    add rsp,40
    ret

# Only fixed labels and printable receipt cells are widened for ConOut.
output:
    sub rsp,40
    lea r8,[rbx+WIDE]
    xor ecx,ecx
.Lwiden:
    movzx eax,byte ptr [rdx+rcx]
    test al,al
    jz .Lsend
    cmp ecx,WIDTH-3
    jae .LtooLong
    mov [r8+rcx*2],ax
    inc ecx
    jmp .Lwiden
.Lsend:
    mov dword ptr [r8+rcx*2],0x000a000d
    mov word ptr [r8+rcx*2+4],0
    mov rcx,[rbx+CONSOLE]
    mov rdx,r8
    call [rcx+8]
    jmp .Lreturn
.LtooLong:
    movabs rax,0x8000000000000004
.Lreturn:
    add rsp,40
    ret

.section .rdata,"a"
title:        .asciz "\r\nESVRI 06-R5 K1   ATTEMPT 1   ENTRY   Page 1   Path numbers in hex"
more:         .asciz "Continued on page 2"
second:       .asciz "ESVRI 06-R5 K1   ATTEMPT 1   ENTRY   Page 2   Path numbers in hex"
clipped:      .asciz "Receipt incomplete. Text limit reached."
no_wait:      .asciz "No pause available."
stall_failed: .asciz "Pause failed. No further wait."
denied:       .asciz "DENIED   SFS lookups=0   Returning."
failed:       .asciz "ALLOWED   SFS lookups=1   FAILED   Returning."
returned:     .asciz "ALLOWED   SFS lookups=1   Interface returned."
