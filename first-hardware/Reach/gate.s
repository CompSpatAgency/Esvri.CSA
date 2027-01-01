.intel_syntax noprefix
.include "Reach/receipt.inc"

# 70 bytes for the device path, 52 for the file. Both include their end nodes.
# The expected copy follows. Handles at +244 and +252.
.text
.global authorize
authorize:
    sub rsp,40
    cmp dword ptr [rbx+D_END],66
    jne .LdeviceSpan
    cmp dword ptr [rbx+F_SIZE],52
    jne .LfileSpan
    cmp byte ptr [rip+expectation],1
    jne .Labsent
    lea rsi,[rip+expected_path]
    lea rdi,[rbx+INPUT+122]
    mov ecx,122
    rep movsb
    mov rax,[rbx+HANDLE]
    mov [rdi],rax
    mov rax,[rbx+IMAGE]
    mov rax,[rax+24]
    mov [rdi+8],rax

    lea rcx,[rbx+INPUT]
    mov edx,260
    lea r8,[rip+permission]
    mov r9d,permission_end-permission
    call loom
    mov [rbx+ANSWER],rax
    cmp rax,1
    jne .LnotOne
    lea r15,[rip+loom_space]
    lea rsi,[rip+usb_roles]
    call check_roles
    jc 1f
    line "USB supplier changed. Permission withheld."
    jmp .Lfinish
1:
    mov rax,[rbx+HANDLE]
    mov [rbx+BOUND],rax
    mov rax,[rbx+OBSERVED]
    mov [rbx+ISSUED],rax
    mov qword ptr [rbx+STATE],1
    mov rcx,rbx
    mov rdx,[rbx+SERVICES]
    call consume
    jmp .Lfinish

.LdeviceSpan:
    line "D differs. Expected one ACPI, PCI, USB and MBR node. END at 0042."
    jmp .Lfinish
.LfileSpan:
    line "F differs. Expected one file node and END at 0030."
    jmp .Lfinish
.Labsent:
    line "No approved path in this image."
    jmp .Lfinish
.LnotOne:
    test rax,rax
    jz .Lzero
    say "Loom refused. Code="
    mov eax,[rbx+ANSWER]
    call hex8
    call next_line
    jmp .Lfinish
.Lzero:
    line "Catena back=0"
    # Find the first mismatch for the screen. The answer stays zero.
    lea rsi,[rip+loom_space+512]
    mov ecx,[rip+loom_space+32]
.Lfind:
    test ecx,ecx
    jz .LnoTrace
    cmp dword ptr [rsi],0x656d6173
    je .Lfound
    add rsi,64
    dec ecx
    jmp .Lfind
.Lfound:
    cmp dword ptr [rsi+32],122
    jne .LnoTrace
    mov rsi,[rsi+40]
    xor ebp,ebp
.Lfirst:
    cmp qword ptr [rsi+rbp*8],1
    jne .Ldifference
    inc ebp
    cmp ebp,122
    jb .Lfirst
    mov rax,[rbx+INPUT+244]
    cmp rax,[rbx+INPUT+252]
    jne .Lhandle
    line "D and F match. Permission withheld."
    jmp .Lfinish
.Lhandle:
    line "D and F match. Loaded Image DeviceHandle changed."
    jmp .Lfinish

.Ldifference:
    say "First mismatch "
    cmp ebp,70
    jae .Lsuffix
    say "D+"
    mov eax,ebp
    call hex16
    cmp ebp,12
    jb .Lacpi
    cmp ebp,18
    jb .Lpci
    cmp ebp,24
    jb .Lusb
    cmp ebp,28
    jb .Lhd
    cmp ebp,32
    jb .Lpart
    cmp ebp,40
    jb .Lstart
    cmp ebp,48
    jb .Lsize
    cmp ebp,52
    jb .Ldisk
    cmp ebp,64
    jb .Lpad
    cmp ebp,65
    jb .Lformat
    je .Lkind
    say " end"
    jmp .Lvalues
.Lsuffix:
    say "F+"
    lea eax,[rbp-70]
    call hex16
    say " file path"
    jmp .Lvalues
.Lacpi:
    say " ACPI"
    jmp .Lvalues
.Lpci:
    say " PCI"
    jmp .Lvalues
.Lusb:
    say " USB"
    jmp .Lvalues
.Lhd:
    say " HD header"
    jmp .Lvalues
.Lpart:
    say " partition number"
    jmp .Lvalues
.Lstart:
    say " start LBA"
    jmp .Lvalues
.Lsize:
    say " length"
    jmp .Lvalues
.Ldisk:
    say " MBR signature"
    jmp .Lvalues
.Lpad:
    say " signature padding"
    jmp .Lvalues
.Lformat:
    say " partition format"
    jmp .Lvalues
.Lkind:
    say " signature type"
.Lvalues:
    say "   saw="
    mov al,[rbx+rbp+INPUT]
    call hex8
    say " expected="
    mov al,[rbx+rbp+INPUT+122]
    call hex8
    call next_line
    jmp .Lfinish
.LnoTrace:
    line "No byte comparison available."
.Lfinish:
    add rsp,40
    ret

# This lookup gets one shot, even if firmware returns an error.
# Use the original receipt and Boot Services table.
# No firmware calls between the last check and the lookup.
.global consume
consume:
    push rbx
    push rsi
    push rdi
    push r12
    push rbp
    sub rsp,48
    cld
    lea rbx,[rip+receipt]
    cmp rcx,rbx
    jne .Lreturn
    cmp qword ptr [rbx+STATE],1
    jne .Lreturn
    mov qword ptr [rbx+STATE],2
    cmp qword ptr [rbx+OUTCOME],0
    jne .Lreturn
    mov r12,rdx
    cmp [rbx+SERVICES],r12
    jne .Lexpired
    mov rax,[rip+active]
    test rax,rax
    jz .Lexpired
    cmp rax,[rbx+OBSERVED]
    jne .Lexpired
    cmp rax,[rbx+ISSUED]
    jne .Lexpired
    cmp qword ptr [rbx+AGREED],1
    jne .Lexpired
    cmp qword ptr [rbx+ANSWER],1
    jne .Lexpired
    cmp qword ptr [rbx+ERROR],0
    jne .Lexpired
    cmp dword ptr [rbx+CLIPPED],0
    jne .Lexpired
    cmp dword ptr [rbx+D_END],66
    jne .Lexpired
    cmp dword ptr [rbx+F_SIZE],52
    jne .Lexpired
    cmp byte ptr [rip+expectation],1
    jne .Lexpired

    mov rbp,[rbx+IMAGE]
    mov rax,[rbx+SUFFIX]
    cmp rax,[rbp+32]
    jne .Lchanged
    lea rsi,[rbx+INPUT]
    mov rdi,[rbx+DEVICE]
    mov ecx,70
    repe cmpsb
    jne .Lchanged
    mov rdi,[rbx+SUFFIX]
    mov ecx,52
    repe cmpsb
    jne .Lchanged
    lea rsi,[rbx+INPUT]
    mov rdi,[rbx+ORIGINAL]
    mov ecx,66
    repe cmpsb
    jne .Lchanged
    add rsi,4
    mov ecx,52
    repe cmpsb
    jne .Lchanged
    lea rdi,[rip+expected_path]
    mov ecx,122
    repe cmpsb
    jne .Lexpired

    mov rcx,[rbx+BOUND]
    test rcx,rcx
    jz .Lswap
    cmp rcx,[rbx+HANDLE]
    jne .Lswap
    cmp rcx,[rsi]
    jne .Lswap
    cmp rcx,[rsi+8]
    jne .Lswap
    cmp rcx,[rbp+24]
    jne .Lswap
    mov qword ptr [rsp+40],0
    lea rdx,[rip+sfs]
    lea r8,[rsp+40]
    mov qword ptr [rbx+OUTCOME],1
    call [r12+152]
    mov rbp,rax
    call remember_error
    line "Catena back=1   Route, MBR, file and DeviceHandle match."
    test rbp,rbp
    jnz .Lstatus
    cmp qword ptr [rsp+40],0
    je .Lnull
    mov qword ptr [rbx+OUTCOME],2
    mov rcx,[rsp+40]
    mov [rbx+VOLUME],rcx
    mov rax,[rip+active]
    mov [rbx+MINT],rax
    mov qword ptr [rsp+40],0
    call trial
    jmp .Lreturn
.Lstatus:
    say "Simple File System returned "
    mov rax,rbp
    call hex64
    call next_line
    jmp .Lreturn
.Lnull:
    line "Simple File System returned success with no interface."
    jmp .Lreturn
.Lswap:
    line "DeviceHandle changed before use."
    jmp .Lreturn
.Lexpired:
    line "No current grant for this observation."
    jmp .Lreturn
.Lchanged:
    line "Path changed between observation and use."
.Lreturn:
    add rsp,48
    pop rbp
    pop r12
    pop rdi
    pop rsi
    pop rbx
    ret

.section .rdata,"a"
.balign 8
sfs:
    .long 0x964e5b22
    .word 0x6459,0x11d2
    .byte 0x8e,0x39,0,0xa0,0xc9,0x69,0x72,0x3b

.global expectation,permission,permission_end
expectation:
    .byte 1
expected_path:
    .byte 2,1,12,0
    .long 0x0a0341d0,0
    .byte 1,1,6,0,0,0x10
    .byte 3,5,6,0,1,0
    .byte 4,1,42,0
    .long 1
    .quad 0x800,0x20000
    .long 0x9afa22db,0,0,0
    .byte 1,1
    .byte 0x7f,0xff,4,0
    .byte 4,4,48,0
    .word 92,'E','F','I',92,'B','O','O','T',92,'B','O','O','T','X','6','4','.','E','F','I',0
    .byte 0x7f,0xff,4,0
.if .-expected_path != 122
.error "Expected D and F must occupy 122 bytes"
.endif
permission:
    .incbin "Reach/USB.esvri"
permission_end:
.section .rdata,"a"
usb_roles:
    .ascii "backeachtiedeachsame0000sameseenwant"
    .ascii "seenbyte0001wantplus0001plusbyte0122byte01220000"
    .ascii "tiedorignowHorig02440008nowH02520008"
    .long 0
