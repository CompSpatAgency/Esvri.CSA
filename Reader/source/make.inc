# AL is the ingredient role. Return an index or eight on absence.
.include "source/role.inc"

# R14 keeps this proposal separate from the published definitions.
# +0 name, +1 registry index, +2 dependencies, +3 unreviewed,
# +4 status, +5 open slots, +6 all slots, +7 progress,
# +8 return source, +9 required source, +10 unresolved, +11 matched claims.
make:
 mov [r12+temporary+40],al
 mov [r12+temporary+32],rsp
 lea rdi,[r12+draft]
 xor eax,eax
 mov ecx,16
 rep stosq
 lea rdi,[r12+rows]
 mov ecx,32
 rep stosq
 lea r14,[r12+mark]
 mov al,[r12+temporary+40]
 mov [r14],al
 call role
 cmp ecx,2
 jb make_bad
 cmp ecx,7
 ja make_bad
 mov [r14+1],cl
 mov byte ptr [r14+2],1
 shl byte ptr [r14+2],cl
 sub ecx,2
 lea rbp,[r12+plans+rcx*8]
 cmp ecx,3
 jb plan_found
 lea rbp,[r12+more-24+rcx*8]
plan_found:
 cmp [rbp],al
 jne make_missing
 mov rax,[rbp]
 call claim
 mov byte ptr [r12+draft],':'
 mov byte ptr [r12+draft+1],'!'
 mov al,[r12+0x1f]
 inc al
 mov [r12+draft+2],al
 mov al,[rbp+6]
 mov [r12+draft+5],al
 mov byte ptr [r12+draft+7],10
open_slot:
 movzx ebx,byte ptr [r14+6]
 cmp ebx,3
 je inputs_done
 mov al,[rbp+rbx+1]
 cmp al,'.'
 je inputs_done
 call find_slot
 test edx,edx
 jnz make_duplicate
 mov [r10],al
 mov byte ptr [r10+1],'N'
 lea rax,[rbp+rbx+1]
 sub rax,r12
 mov [r10+2],ax
 inc byte ptr [r14+6]
 jmp open_slot
inputs_done:
 mov [r14+5],bl
 add bl,'0'
 mov [r12+draft+3],bl
round:
 mov byte ptr [r14+7],0
 mov byte ptr [r14+10],0
 mov r13d,rules
rule:
 mov al,[r14]
 cmp [r12+r13],al
 jne following
 mov al,[r12+r13+1]
 call find_slot
 test edx,edx
 jz new_rule
 cmp [r10+2],r13w
 jne make_duplicate
 jmp following
new_rule:
 cmp byte ptr [r14+6],10
 jae make_bad
 movzx ebx,byte ptr [r14+6]
 sub bl,[r14+5]
 cmp bl,7
 jae make_bad
 lea r11,[r12+draft+8+rbx*8]
 mov al,[r12+r13+2]
 movzx edx,byte ptr [r12+r13+6]
 mov ah,dl
 call binding
 test r9d,r9d
 jz make_missing
 movzx r8d,byte ptr [r12+r9+4]
 sub r8d,'0'
 cmp r8d,3
 ja make_bad
 xor ebx,ebx
need:
 cmp ebx,r8d
 je enough
 lea rdi,[r12+r13+3]
 mov al,[rdi+rbx]
 cmp al,'.'
 je make_arity
 cmp al,'a'
 jb symbolic_need
 cmp al,'j'
 ja make_bad
 mov [r12+temporary+rbx],al
 cmp al,'i'
 jae another
 movzx ecx,al
 sub ecx,'a'
 lea rdx,[rip+constants]
 mov rdx,[rdx+rcx*8]
 cmp rdx,[r12+values+rcx*8]
 je another
 mov byte ptr [r14+3],1
 jmp another
symbolic_need:
 call find_slot
 test edx,edx
 jz defer
 cmp byte ptr [r10+1],'N'
 jne make_type
 mov [r12+temporary+rbx],dl
another:
 inc ebx
 jmp need
enough:
 cmp ebx,3
 je matched
 lea rdi,[r12+r13+3]
 cmp byte ptr [rdi+rbx],'.'
 jne make_arity
matched:
 mov al,[r12+r13+1]
 call find_slot
 mov [r10],al
 mov al,[r12+r9+5]
 mov [r10+1],al
 mov [r10+2],r13w
 mov [r10+4],r9w
 mov byte ptr [r10+6],255
 mov byte ptr [r10+7],'.'
 mov byte ptr [r10+8],'.'
 cmp byte ptr [r12+r9+3],'C'
 jne emit
 mov al,[r12+r9+2]
 call role
 cmp ecx,8
 je make_missing
 cmp cl,[r14+1]
 je make_cycle
 mov [r10+6],cl
 mov edx,ecx
 shl edx,4
 movzx eax,word ptr [r12+refs+rdx]
 test eax,eax
 jz make_missing
 mov [r10+7],ax
 mov al,[r12+refs+rdx+2]
 movzx edi,byte ptr [r14+1]
 bt eax,edi
 jc make_cycle
 or [r14+2],al
 mov al,[r12+refs+rdx+3]
 or [r14+3],al
 shl ecx,6
 mov al,[r12+live+rcx+3]
 sub al,'0'
 cmp al,r8b
 jne make_arity
 mov al,[r12+live+rcx+5]
 cmp al,[r10+1]
 jne make_type
emit:
 mov al,[r12+r13+2]
 mov [r11],al
 mov ax,[r10+7]
emit_id:
 mov [r11+1],ax
 mov word ptr [r11+3],0x2e2e
 mov byte ptr [r11+5],'.'
 mov al,[r12+r13+6]
 mov [r11+6],al
 mov byte ptr [r11+7],10
 xor ebx,ebx
emit_arg:
 cmp ebx,r8d
 je emitted
 movzx eax,byte ptr [r12+temporary+rbx]
 mov [r10+rbx+9],al
 cmp al,'a'
 jae write_arg
 dec eax
 mov edx,eax
 shl edx,4
 mov cl,[r12+rows+rdx+12]
 mov [r10+rbx+13],cl
 movzx ecx,byte ptr [r14+6]
 lea ecx,[rbx+rcx*4+4]
 mov [r12+rows+rdx+12],cl
 add al,'0'
write_arg:
 mov [r11+rbx+3],al
 inc ebx
 jmp emit_arg
emitted:
 mov rax,[r12+r13]
 call claim
 inc byte ptr [r14+6]
 inc byte ptr [r14+7]
 jmp following
defer:
 inc byte ptr [r14+10]
following:
 add r13d,8
 cmp r13d,stop_rules
 jb rule
 cmp byte ptr [r14+10],0
 je choose
 cmp byte ptr [r14+7],0
 jne round
 jmp make_unresolved
choose:
 mov al,[rbp+4]
 cmp al,'.'
 je make_return
 call find_slot
 test edx,edx
 jz make_return
 mov [r14+8],dl
 mov al,[r10+1]
 cmp al,[rbp+6]
 jne make_type
 add dl,'0'-1
 mov [r12+draft+6],dl
 mov al,[rbp+5]
 cmp al,'.'
 je check_claims
 call find_slot
 test edx,edx
 jz make_missing
 mov [r14+9],dl
check_claims:
 mov al,[r14+6]
 sub al,[r14+5]
 add al,'0'
 mov [r12+draft+4],al
 lea rsi,[rip+required]
 lea rdi,[rip+endbook]
 mov al,[r14]
 xor edx,edx
count_claims:
 cmp al,[rsi]
 jne advance_claim
 inc edx
advance_claim:
 add rsi,8
 cmp rsi,rdi
 jb count_claims
 cmp dl,[r14+11]
 je ready_product
 mov byte ptr [r14+3],1
ready_product:
 movzx ebx,byte ptr [r14+1]
 shl ebx,4
 cmp word ptr [r12+refs+rbx],0
 je install
# Leave the live definition alone.
 mov al,12
 jmp make_end
install:
 mov edx,ebx
 shl edx,2
 lea rsi,[r12+draft]
 lea rdi,[r12+live+rdx]
 mov ecx,8
 rep movsq
 lea rsi,[r12+draft]
 lea rdi,[r12+held+rdx]
 mov ecx,8
 rep movsq
 shl edx,2
 lea rsi,[r12+rows]
 lea rdi,[r12+matrix+rdx]
 mov ecx,32
 rep movsq
# Keep the previous consumer for each call in the spare part of its matrix.
 movzx ecx,byte ptr [r14+5]
attach:
 cmp cl,[r14+6]
 jae attached
 mov edi,ecx
 shl edi,4
 lea edi,[rdi+rdx+matrix]
 movzx eax,byte ptr [r12+rdi+6]
 cmp al,255
 je next_attachment
 shl eax,4
 mov si,[r12+refs+rax+8]
 lea r8d,[rdx+rcx*2+matrix+0xb0]
 mov [r12+r8],si
 mov [r12+refs+rax+8],di
next_attachment:
 inc ecx
 jmp attach
attached:
 mov ax,[r14+2]
 mov [r12+refs+rbx+2],ax
 mov eax,[r14+6]
 mov [r12+refs+rbx+4],eax
 inc byte ptr [r12+0x1f]
 mov ax,[r12+draft+1]
publish_ref:
 mov [r12+refs+rbx],ax
 mov al,1
make_end:
 mov [r14+4],al
 mov rsp,[r12+temporary+32]
 ret
make_missing:
 mov al,2
 jmp make_end
make_duplicate:
 mov al,3
 jmp make_end
make_cycle:
 mov al,4
 jmp make_end
make_arity:
 mov al,6
 jmp make_end
make_bad:
 mov al,7
 jmp make_end
make_return:
 mov al,8
 jmp make_end
make_type:
 mov al,15
 jmp make_end
make_unresolved:
 mov al,19
 jmp make_end

# One-based result in EDX. R10 points to the matching row or first free row.
find_slot:
 lea r10,[r12+rows]
 xor edx,edx
find_more:
 cmp dl,[r14+6]
 je not_yet
 inc edx
 cmp al,[r10]
 je found_slot
 add r10,16
 jmp find_more
not_yet:
 xor edx,edx
found_slot:
 ret

# The allowed construction records are supplied separately from the recipe.
claim:
 lea rsi,[rip+required]
 lea rdi,[rip+endbook]
test_clause:
 cmp rax,[rsi]
 je recognized
 add rsi,8
 cmp rsi,rdi
 jb test_clause
 mov byte ptr [r14+3],1
 ret
recognized:
 inc byte ptr [r14+11]
 ret

# Preserve order of the two marks. No default on zero or multiple matches.
.include "source/binding.inc"
