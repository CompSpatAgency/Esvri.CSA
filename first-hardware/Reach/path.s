.intel_syntax noprefix
.include "Reach/receipt.inc"

.equ ACPI,1
.equ PCI,2
.equ USB,4
.equ UNIT,8
.equ HD,16
.equ DEVICE_LIMIT,512
.equ NODES,14

# RSI is the node, EBP the offset, R14D the length, R15D the remaining count.
# The firmware supplies no allocation size. Limit the walk even for a missing end.
.text
.global device_path
device_path:
    line "D  DeviceHandle path"
    mov rsi,[rbx+DEVICE]
    mov rax,rsi
    add rax,DEVICE_LIMIT
    jc .Lwrap
    xor ebp,ebp
    mov r15d,NODES
device_node:
    say "D+"
    mov eax,ebp
    call hex16
    say " "
    cmp ebp,DEVICE_LIMIT-4
    ja .Lheader
    movzx r14d,word ptr [rsi+2]
    mov al,[rsi]
    call hex8
    say "/"
    mov al,[rsi+1]
    call hex8
    say " len="
    mov eax,r14d
    call hex16
    say "  "
    cmp r14d,4
    jb .Lshort
    lea eax,[rbp+r14]
    cmp eax,DEVICE_LIMIT
    ja .Lbounds
    cmp byte ptr [rsi],0x7f
    je device_end
    cmp byte ptr [rsi],1
    jb .Lreserved
    cmp byte ptr [rsi],5
    ja .Lreserved
    test r15d,r15d
    jz .Lcount
    dec r15d
    movzx eax,word ptr [rsi]
    test dword ptr [rbx+SEEN],HD
    jnz .LafterHD
    cmp eax,0x0102
    je root_node
    cmp eax,0x0101
    je pci_node
    cmp eax,0x0501
    je controller_node
    cmp eax,0x0503
    je usb_node
    cmp eax,0x1103
    je unit_node
    cmp eax,0x0104
    je partition_node
    cmp eax,0x0404
    je .LfileInDevice
    cmp eax,0x1003
    je .Lwwid
    cmp eax,0x0f03
    je .Lclass
    # Preserve short unrecognised nodes as opaque bytes. Never infer a port.
    cmp r14d,24
    ja .Lopaque
    say "Unsupported "
    lea rdx,[rsi+4]
    lea ecx,[r14-4]
    call raw_bytes
    jmp .Lnext

root_node:
    cmp r14d,12
    jne .LacpiLength
    say "ACPI HID="
    mov eax,[rsi+4]
    call hex32
    say " UID="
    mov eax,[rsi+8]
    call hex32
    test dword ptr [rbx+SEEN],PCI|USB
    jnz .Lorder
    or dword ptr [rbx+SEEN],ACPI
    jmp .Lnext
pci_node:
    cmp r14d,6
    jne .LpciLength
    say "PCI device="
    mov al,[rsi+5]
    call hex8
    say " function="
    mov al,[rsi+4]
    call hex8
    test dword ptr [rbx+SEEN],USB
    jnz .Lorder
    or dword ptr [rbx+SEEN],PCI
    jmp .Lnext
controller_node:
    cmp r14d,8
    jne .LctrlLength
    say "Controller="
    mov eax,[rsi+4]
    call hex32
    test dword ptr [rbx+SEEN],USB
    jnz .Lorder
    jmp .Lnext
usb_node:
    cmp r14d,6
    jne .LusbLength
    say "USB parent port="
    mov al,[rsi+4]
    call hex8
    say " interface="
    mov al,[rsi+5]
    call hex8
    test dword ptr [rbx+SEEN],UNIT
    jnz .Lorder
    or dword ptr [rbx+SEEN],USB
    jmp .Lnext
unit_node:
    cmp r14d,5
    jne .LunitLength
    say "Logical unit="
    mov al,[rsi+4]
    call hex8
    test dword ptr [rbx+SEEN],USB
    jz .Lorder
    test dword ptr [rbx+SEEN],UNIT
    jnz .Lorder
    or dword ptr [rbx+SEEN],UNIT
    jmp .Lnext
partition_node:
    cmp r14d,42
    jne .LhdLength
    or dword ptr [rbx+SEEN],HD
    call partition
.Lnext:
    call next_line
    add ebp,r14d
    add rsi,r14
    jmp device_node

device_end:
    cmp r14d,4
    jne .LendLength
    cmp byte ptr [rsi+1],1
    je .Lmultiple
    cmp byte ptr [rsi+1],0xff
    jne .LbadEnd
    mov [rbx+D_END],ebp
    say "END"
    test dword ptr [rbx+SEEN],ACPI
    jnz .LhasRoot
    say "  No ACPI"
.LhasRoot:
    test dword ptr [rbx+SEEN],PCI
    jnz .LhasPci
    say "  No PCI"
.LhasPci:
    test dword ptr [rbx+SEEN],USB
    jnz .LhasUsb
    say "  No USB node"
.LhasUsb:
    test dword ptr [rbx+SEEN],HD
    jnz .LhasHD
    say "  No HD node"
.LhasHD:
    jmp next_line

.Lwrap:
    line "D address wraps within walk limit."
    ret
.Lheader:
    line "No room for end header within 0200 hex bytes."
    ret
.Lshort:
    line "Length below header size 0004."
    ret
.Lbounds:
    line "Node extends past 0200 hex byte limit."
    ret
.Lcount:
    line "Node limit 0E reached before end."
    ret
.Lopaque:
    line "Unsupported node longer than 0018 hex bytes."
    ret
.Lreserved:
    line "Reserved device path type."
    ret
.Lwwid:
    line "USB WWID does not specify a parent port."
    ret
.Lclass:
    line "USB class does not specify a parent port."
    ret
.LacpiLength:
    line "ACPI needs 000C."
    ret
.LpciLength:
    line "PCI needs 0006."
    ret
.LctrlLength:
    line "Controller needs 0008."
    ret
.LusbLength:
    line "USB needs 0006."
    ret
.LunitLength:
    line "Logical unit needs 0005."
    ret
.LhdLength:
    line "HD needs 002A. Partition fields withheld."
    ret
.LendLength:
    line "End needs 0004."
    ret
.Lorder:
    line "  Out of order."
    ret
.LfileInDevice:
    line "File node in device path."
    ret
.LafterHD:
    cmp eax,0x0104
    je .Lduplicate
    line "Unexpected node after partition."
    ret
.Lduplicate:
    line "Second HD node. Ambiguous partition."
    ret
.Lmultiple:
    line "More than one device instance."
    ret
.LbadEnd:
    line "Unknown end subtype."
    ret
