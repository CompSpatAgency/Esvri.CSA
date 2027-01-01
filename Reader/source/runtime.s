.include "source/map.inc"
start:
 movabs r15,0x3152544e52565345
 cld
 lea r12,[rip+mail]
 lea rsi,[rip+mail]
 lea rdi,[r12+mirror]
 mov ecx,mirror/8
 repe cmpsq
 jne impaired
 mov ebp,[r12+control+4]
 mov eax,[r12+control]
 cmp eax,mirror
 ja impaired
 test al,63
 jne impaired
advance:
 cmp ebp,table
 jb impaired
 test ebp,63
 jnz impaired
 cmp ebp,[r12+control]
 jae impaired
 cmp byte ptr [r12+rbp+8],':'
 jne impaired
 mov ecx,[r12+control+8]
 cmp ecx,0x400000
 jae budget
 lea rsi,[rip+journal]
 mov [rsi+rcx*2],bp
 inc dword ptr [r12+control+8]
 mov [r12+control+20],ebp
 movzx eax,word ptr [r12+rbp+26]
 movzx edx,word ptr [r12+rbp+28]
 movzx r8d,word ptr [r12+rbp+30]
 mov rax,[r12+rax+16]
 mov rdx,[r12+rdx+16]
 mov r8,[r12+r8+16]
 movzx ecx,byte ptr [r12+rbp+9]
 cmp ecx,16
 ja impaired
 lea rsi,[rip+ops]
 movsxd rcx,dword ptr [rsi+rcx*4]
 add rsi,rcx
 jmp rsi
ops:
.long stop-ops,assign-ops,add_values-ops,sub_values-ops,multiply-ops
.long intersection-ops,union_bits-ops,left_bits-ops,right_bits-ops
.long equal_values-ops,smaller-ops,signed_less-ops,read_bytes-ops
.long write_bytes-ops,invoke-ops,descend-ops,ascend-ops
add_values:
 add rax,rdx
 jc no
 jmp assign
sub_values:
 sub rax,rdx
 jo no
 jmp assign
multiply:
 mul rdx
 jc no
 jmp assign
intersection:
 and rax,rdx
 jmp assign
union_bits:
 or rax,rdx
 jmp assign
left_bits:
 mov ecx,edx
 shl rax,cl
 jmp assign
right_bits:
 mov ecx,edx
 shr rax,cl
 jmp assign
equal_values:
 cmp rax,rdx
 je yes
 jmp no
smaller:
 cmp rax,rdx
 jb yes
 jmp no
signed_less:
 cmp rax,rdx
 jl yes
 jmp no
read_bytes:
 call bounds
 xor eax,eax
fetch:
 shl rax,8
 mov al,[rsi+rdx-1]
 dec edx
 jne fetch
 jmp assign
write_bytes:
 cmp rax,8192
 jb no
 call bounds
 mov rax,r8
deposit:
 mov [rsi],al
 shr rax,8
 inc rsi
 dec edx
 jnz deposit
 jmp yes
bounds:
 cmp rax,12288
 ja access_error
 lea rcx,[rdx-1]
 cmp rcx,7
 ja access_error
 lea rcx,[rax+rdx]
 cmp rcx,12288
 ja access_error
 lea rsi,[r12+rax+arena]
 ret
access_error:
 pop rcx
 jmp no
descend:
 mov ecx,[r12+control+16]
 cmp ecx,32
 jae budget
 mov ax,[r12+rbp+36]
 mov [r12+rcx*2+control+32],ax
 inc dword ptr [r12+control+16]
 jmp yes
ascend:
 sub dword ptr [r12+control+16],1
 jc impaired
 mov ecx,[r12+control+16]
 movzx ebp,word ptr [r12+rcx*2+control+32]
 jmp advance
invoke:
 mov [r12+0x30],rax
 mov [r12+0x38],rdx
 mov [r12+0x40],r8
 mov rax,[r12+0xc0]
 cmp rax,2048
 jae budget
 inc rax
 mov [r12+0x20],rax
 push rbp
 lea r15,[rsp-8]
 call next_request
 pop rbp
 mov eax,[r12+0xc0]
 dec eax
 shl eax,12
 lea rdi,[rip+history]
 add rdi,rax
 mov rsi,r12
 mov ecx,512
 rep movsq
 cmp byte ptr [r12+0xc8],1
 jne no
 mov rax,[r12+0xc0]
 cmp [r12+0x108],rax
 jne impaired
 mov rax,[r12+0x100]
assign:
 movzx ecx,word ptr [r12+rbp+32]
 mov [r12+rcx+16],rax
yes:
 movzx ebp,word ptr [r12+rbp+34]
 jmp advance
no:
 movzx ebp,word ptr [r12+rbp+36]
 jmp advance
budget:
 mov al,51
 jmp stop
impaired:
 mov al,52
stop:
 mov [r12+control+12],al
 mov al,'Q'
 out 0xe9,al
halt:
 pause
 jmp halt
.include "source/role.inc"
.include "source/binding.inc"
.include "source/number.inc"
.include "source/visit.inc"
roles:
.ascii "DSABCJMR"
.org 0x2ff0
.data
mail:
.zero extent
.bss
journal:
.zero 0x800000
history:
.zero 0x800000
