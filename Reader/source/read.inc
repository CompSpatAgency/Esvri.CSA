read_path:
 xor eax,eax
 mov [r12+links+16],rax
 lea rdi,[r12+plans]
 mov ecx,(stop_rules-plans)/8
 rep stosq
 lea rdi,[r12+live+128]
 mov ecx,24
 rep stosq
 lea rdi,[r12+held+128]
 mov ecx,24
 rep stosq
 mov [r12+refs+8],rax
 mov [r12+refs+24],rax
 lea rdi,[r12+refs+32]
 mov ecx,(sheet-refs-32)/8
 rep stosq
 lea rdi,[r12+logbook]
 mov ecx,32
 rep stosq
 mov byte ptr [r12+0x1f],'0'
read_spans:
 lea rbp,[r12+logbook]
 mov al,[r12+sheet+8]
 sub al,'0'
 cmp al,7
 ja broken
 mov [rbp],al
 mov al,[r12+sheet+9]
 mov [rbp+1],al
# Count all matching spans. Keep the first match and the last rival.
at_state:
 movzx edx,byte ptr [rbp+2]
 mov al,[rbp+1]
 cmp al,[r12+sheet+10]
 je at_end
 cmp dl,[rbp]
 jae unfinished
 movzx eax,byte ptr [rbp+3]
 shl eax,4
 lea rbx,[r12+rax+path]
 mov al,[rbp+1]
 mov [rbx],al
 mov [rbx+1],dl
 mov r8d,first
edge:
 mov al,[r12+r8]
 cmp al,'.'
 je next_edge
 cmp al,[rbx]
 jne next_edge
 inc byte ptr [rbx+2]
 mov al,[r12+r8+1]
 mov r9d,spells
 xor r10d,r10d
target:
 cmp al,[r12+r9]
 jne next_target
 test r10d,r10d
 jnz ambiguous
 mov r10d,r9d
next_target:
 add r9d,16
 cmp r9d,parts
 jb target
 test r10d,r10d
 jz missing
 movzx ecx,byte ptr [r12+r10+4]
 sub ecx,'0'
 test ecx,ecx
 jz broken
 cmp ecx,7
 ja broken
 lea eax,[rcx+rdx]
 cmp al,[rbp]
 ja next_edge
 lea rdi,[r12+rdx+sheet]
 lea rsi,[r12+r10+5]
compare_span:
 repe cmpsb
 jne next_edge
 inc byte ptr [rbx+3]
 cmp byte ptr [rbx+3],1
 jne record_rival
 mov [rbx+4],r8w
 mov [rbx+6],r10w
 jmp next_edge
record_rival:
 mov [rbp+16],r8w
 mov [rbp+18],r10w
next_edge:
 add r8d,8
 cmp r8d,spells
 jb edge
 cmp byte ptr [rbx+2],0
 je missing
 cmp byte ptr [rbx+3],0
 je no_span
 cmp byte ptr [rbx+3],1
 jne ambiguous
 movzx edi,word ptr [rbx+6]
 mov eax,[r12+rdi]
 mov [rbx+8],eax
 mov [rbp+1],ah
 mov al,[r12+rdi+4]
 sub al,'0'
 mov [rbx+12],al
 add [rbp+2],al
 inc byte ptr [rbp+3]
 jmp at_state
at_end:
 cmp dl,[rbp]
 jne trailing
 cmp byte ptr [rbp+3],0
 je unfinished
gather:
# A span brings in only its own pieces. Keep the originating visit for each.
 mov byte ptr [rbp+6],1
place:
 movzx eax,byte ptr [rbp+5]
 cmp al,[rbp+3]
 je placed
 shl eax,4
 lea ebx,[rax+path]
 mov dl,[r12+rbx+10]
 cmp dl,'.'
 je next_place
 xor ecx,ecx
 mov edi,parts
piece:
 cmp dl,[r12+rdi]
 jne next_piece
 cmp word ptr [r12+rcx*2+logbook+0xa0],0
 jne ambiguous
 mov [r12+rcx*2+logbook+0xa0],bx
 mov rax,[r12+rdi+8]
 mov [r12+rcx*8+plans],rax
next_piece:
 add edi,16
 inc ecx
 cmp ecx,13
 jb piece
next_place:
 inc byte ptr [rbp+5]
 jmp place
placed:
 mov byte ptr [rbp+5],0
 mov byte ptr [rbp+6],2
# Keep the ID returned by make. A later span can call it.
build_next:
 lea rbp,[r12+logbook]
 movzx eax,byte ptr [rbp+5]
 cmp al,[rbp+3]
 je built
 shl eax,4
 lea rbx,[r12+rax+path]
 mov al,[rbx+11]
 cmp al,'.'
 je next_product
 mov [rbp+4],al
 push rbx
 call make
 pop rbx
 mov [rbx+13],al
 cmp al,1
 jne finish
 movzx edx,byte ptr [r12+mark+1]
 shl edx,4
 mov ax,[r12+refs+rdx]
 mov [rbx+14],ax
 call offer
next_product:
 inc byte ptr [r12+logbook+5]
 jmp build_next
built:
 movzx edx,byte ptr [rbp+3]
 dec edx
 shl edx,4
 cmp byte ptr [r12+rdx+path+13],1
 jne unavailable
 mov byte ptr [rbp+6],3
 ret
refuse no_span,20
refuse unfinished,21
refuse trailing,22

# A selected clause can also ask for a connection to a later span.
# Fill a free row with the supplier's role and signature.
offer:
 sub rbx,r12
 movzx r11d,byte ptr [r12+mark+1]
 shl r11d,6
 add r11d,live
 mov r8d,parts
 xor ecx,ecx
look_offer:
 cmp [r12+rcx*2+logbook+0xa0],bx
 jne next_offer
 mov dl,[r12+r8+1]
 cmp dl,'.'
 je next_offer
 cmp byte ptr [r12+r8+2],'C'
 jne wrong_type
 movzx edi,byte ptr [r12+logbook+3]
 shl edi,4
 add edi,path
 lea esi,[rbx+16]
 xor r10d,r10d
find_user:
 cmp esi,edi
 jae matched_user
 cmp dl,[r12+rsi+10]
 jne more_users
 test r10d,r10d
 jnz ambiguous
 mov r10d,esi
more_users:
 add esi,16
 jmp find_user
matched_user:
 test r10d,r10d
 jz missing
 mov al,[r12+r10+11]
 cmp al,[r12+r8+8]
 jne missing
 cmp byte ptr [r12+links+19],0
 jne ambiguous
 mov [r12+logbook+0xc0],bx
 mov [r12+logbook+0xc2],r10w
 mov [r12+logbook+0xc4],r8w
 mov [r12+logbook+0xc6],r11w
 mov ax,[r12+r11+1]
 cmp ax,[r12+rbx+14]
 jne stale
 mov [r12+logbook+0xc8],ax
 mov al,[r12+r8+10]
 mov [r12+links+16],al
 mov al,[r12+r8+14]
 mov [r12+links+17],al
 mov al,[r12+rbx+11]
 mov [r12+links+18],al
 mov al,[r12+r11+3]
 mov [r12+links+20],al
 mov al,[r12+r11+5]
 mov [r12+links+21],al
 mov word ptr [r12+links+22],0x0a2e
 mov al,[r12+r8+2]
attach_offer:
 mov [r12+links+19],al
next_offer:
 inc ecx
 add r8d,16
 cmp ecx,13
 jb look_offer
 ret
