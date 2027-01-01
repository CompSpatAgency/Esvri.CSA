.intel_syntax noprefix
.include "Reach/receipt.inc"

.text
.global catena_load
catena_load:
    push rbp
    push rbx
    push rsi
    push rdi
    push r12
    push r13
    push r14
    push r15
    sub rsp,56
    cld
    mov rbx,r8
    mov r13,rcx
    cmp dword ptr [rdx+12],104
    jb .LnoServices
    mov r12,[rdx+96]
    test r12,r12
    jz .LnoServices
    movabs rax,0x56524553544f4f42
    cmp [r12],rax
    jne .LbadServices
    cmp dword ptr [r12+12],160
    jb .Lshort
    cmp dword ptr [r12+12],256
    jb .Llookup
    mov rax,[r12+248]
    mov [rbx+STALL],rax
.Llookup:
    cmp qword ptr [r12+152],0
    je .LnoLookup
    mov [rbx+SERVICES],r12
    test r13,r13
    jz .LnoImage

    mov rcx,r13
    lea rdx,[rip+.Lloaded]
    mov qword ptr [rsp+40],0
    lea r8,[rsp+40]
    call [r12+152]
    test rax,rax
    jnz .LimageError
    mov rax,[rsp+40]
    test rax,rax
    jz .LnullImage
    cmp dword ptr [rax],0x1000
    jb .Lrevision
    mov [rbx+IMAGE],rax
    mov rdx,[rax+32]
    mov [rbx+SUFFIX],rdx
    mov rcx,[rax+24]
    mov [rbx+HANDLE],rcx
    test rcx,rcx
    jz .LnoDevice

    # Only ask the device that supplied this image. Keep the suffix even on failure.
    lea rdx,[rip+.Lpath]
    lea r8,[rbx+DEVICE]
    call [r12+152]
    test rax,rax
    jnz .LpathError
    cmp qword ptr [rbx+DEVICE],0
    je .LnullPath
    call device_path
    jmp .Lfile

.LnoDevice:
    line "Loaded image has no DeviceHandle. No device path."
    jmp .Lfile
.LnullPath:
    line "DeviceHandle returned a null device path."
    jmp .Lfile
.LpathError:
    mov qword ptr [rbx+DEVICE],0
    call remember_error
    mov rbp,rax
    say "Device path lookup returned "
    mov rax,rbp
    call hex64
    call next_line
.Lfile:
    call file_path
    cmp dword ptr [rbx+D_END],0
    je .Lincomplete
    cmp dword ptr [rbx+F_SIZE],0
    je .Lincomplete

    # Save the device path and suffix before asking for the full path.
    cmp dword ptr [rbx+D_END],66
    jne .Lfull
    cmp dword ptr [rbx+F_SIZE],52
    jne .Lfull
    lea rdi,[rbx+INPUT]
    mov rsi,[rbx+DEVICE]
    mov ecx,70
    rep movsb
    mov rsi,[rbx+SUFFIX]
    mov ecx,52
    rep movsb
.Lfull:
    # Compare only with the load path on the original image handle.
    mov rcx,r13
    lea rdx,[rip+.Lwhole]
    mov qword ptr [rsp+40],0
    lea r8,[rsp+40]
    call [r12+152]
    test rax,rax
    jnz .LwholeError
    mov rdi,[rsp+40]
    test rdi,rdi
    jz .LnullWhole
    mov [rbx+ORIGINAL],rdi
    # Check against the copy in case the call changed either path.
    cmp dword ptr [rbx+D_END],66
    jne .Lcompare
    cmp dword ptr [rbx+F_SIZE],52
    jne .Lcompare
    lea rsi,[rbx+INPUT]
    mov rdi,[rbx+DEVICE]
    mov ecx,70
    repe cmpsb
    jne .Lchanged
    mov rdi,[rbx+SUFFIX]
    mov ecx,52
    repe cmpsb
    jne .Lchanged
    mov rdi,[rbx+ORIGINAL]
.Lcompare:
    call compare_path
    jnc .Lleave
    mov qword ptr [rbx+AGREED],1
    call authorize
    jmp .Lleave

.Lchanged:
    line "Device or file bytes changed during load path lookup."
    jmp .Lleave
.LnoServices:
    line "No Boot Services field or table."
    jmp .Lleave
.LbadServices:
    line "Boot Services signature differs."
    jmp .Lleave
.Lshort:
    line "Boot Services table ends before HandleProtocol."
    jmp .Lleave
.LnoLookup:
    line "HandleProtocol unavailable."
    jmp .Lleave
.LnoImage:
    line "No image handle."
    jmp .Lleave
.LnullImage:
    line "Loaded Image returned a null interface."
    jmp .Lleave
.Lrevision:
    line "Loaded Image revision below 1000 hex."
    jmp .Lleave
.Lincomplete:
    line "Device or file portion incomplete. Load path not compared."
    jmp .Lleave
.LnullWhole:
    line "No full load path on image handle."
    jmp .Lleave
.LimageError:
    call remember_error
    mov rbp,rax
    say "Loaded Image lookup returned "
    jmp .Lstatus
.LwholeError:
    call remember_error
    mov rbp,rax
    say "Full load path lookup returned "
.Lstatus:
    mov rax,rbp
    call hex64
    call next_line
.Lleave:
    add rsp,56
    pop r15
    pop r14
    pop r13
    pop r12
    pop rdi
    pop rsi
    pop rbx
    pop rbp
    ret

.section .rdata,"a"
.p2align 3
.Lloaded:
    .long 0x5b1b31a1
    .word 0x9562,0x11d2
    .byte 0x8e,0x3f,0,0xa0,0xc9,0x69,0x72,0x3b
.Lpath:
    .long 0x09576e91
    .word 0x6d3f,0x11d2
    .byte 0x8e,0x39,0,0xa0,0xc9,0x69,0x72,0x3b
.Lwhole:
    .long 0xbc62157e
    .word 0x3e33,0x4fec
    .byte 0x99,0x20,0x2d,0x3b,0x36,0xd7,0x50,0xdf
