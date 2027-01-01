# The address of a record is also its issued reference.
# Names are resolved only after the last forward declaration.
weave:
 lea rsi,[rip+spec]
 lea r13,[rip+spec_end]
 mov ebx,table
declare_record:
 call token
 mov r14,rax
 cmp rax,'%'
 je begin_links
 cmp ebx,mirror
 jae crowded
 call token
 call seek
 cmp edi,ebx
 jne duplicate
 mov [r12+rbx],rax
 mov [r12+rbx+8],r14b
 lea rax,[rip+spec]
 mov rdx,rsi
 sub rdx,rax
 mov [r12+rbx+10],dx
 cmp r14,':'
 je defer_row
 call token
 cmp r14,'='
 je literal_token
 cmp r14,'!'
 je numeric_token
 cmp r14,'#'
 je numeric_token
 cmp r14,'~'
 jne malformed
numeric_token:
 mov rdi,rsi
 sub rdi,rcx
 xor eax,eax
read_nibble:
 movzx edx,byte ptr [rdi]
 sub edx,48
 cmp edx,9
 jbe decimal_digit
 sub edx,17
 cmp edx,5
 ja malformed
 add edx,10
decimal_digit:
 shl rax,4
 or rax,rdx
 inc rdi
 dec ecx
 jnz read_nibble
literal_token:
 mov [r12+rbx+16],rax
 jmp another_record
defer_row:
 mov ebp,7
skip_arguments:
 call token
 dec ebp
 jne skip_arguments
another_record:
 add ebx,64
 jmp declare_record
begin_links:
 mov [r12+control],ebx
 call token
 call seek
 cmp edi,ebx
 je unresolved
 cmp byte ptr [r12+rdi+8],':'
 jne kind_error
 mov [r12+control+4],edi
 call spaces
 cmp rsi,r13
 jne malformed
 mov ebp,table
walk_rows:
 cmp ebp,ebx
 jae woven
 cmp byte ptr [r12+rbp+8],':'
 jne other_row
 lea rsi,[rip+spec]
 movzx eax,word ptr [r12+rbp+10]
 add rsi,rax
 xor r14d,r14d
walk_edge:
 call token
 cmp r14d,5
 jb named
 cmp rax,'.'
 jne named
 lea edi,[rbp+64]
 jmp located
named:
 call seek
located:
 cmp edi,ebx
 jae unresolved
 mov dl,[r12+rdi+8]
 test r14d,r14d
 jnz operand
 cmp dl,'!'
 jne kind_error
 mov rax,[r12+rdi+16]
 cmp rax,18
 ja malformed
 mov [r12+rbp+9],al
 jmp attach_edge
operand:
 cmp r14d,4
 ja target_row
 cmp dl,'~'
 je attach_edge
 cmp r14d,4
 je kind_error
 cmp dl,'='
 je attach_edge
 cmp dl,'#'
 jne kind_error
 jmp attach_edge
target_row:
 cmp dl,':'
 jne kind_error
attach_edge:
 lea edx,[rbp+r14*2+24]
 mov [r12+rdx],di
 mov ax,[r12+rdi+12]
 mov [r12+rdx+16],ax
 mov [r12+rdi+12],dx
 inc r14d
 cmp r14d,7
 jb walk_edge
other_row:
 add ebp,64
 jmp walk_rows
woven:
 ret
seek:
 mov edi,table
seek_more:
 cmp edi,ebx
 jae seek_end
 cmp [r12+rdi],rax
 je seek_end
 add edi,64
 jmp seek_more
seek_end:
 ret
spaces:
 cmp rsi,r13
 jae spaced
 cmp byte ptr [rsi],32
 ja spaced
 inc rsi
 jmp spaces
spaced:
 ret
token:
 call spaces
 xor eax,eax
 xor ecx,ecx
word_more:
 cmp rsi,r13
 jae word_end
 movzx edx,byte ptr [rsi]
 cmp dl,32
 jbe word_end
 cmp ecx,64
 jae malformed
 shl rdx,cl
 or rax,rdx
 inc rsi
 add ecx,8
 jmp word_more
word_end:
 test ecx,ecx
 jz malformed
 shr ecx,3
 ret
refuse malformed,40
refuse crowded,41
refuse duplicate,42
refuse unresolved,43
refuse kind_error,44
