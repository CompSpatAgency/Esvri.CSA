role:
 lea rdx,[rip+roles]
 xor ecx,ecx
role_next:
 cmp al,[rdx+rcx]
 je role_done
 inc ecx
 cmp ecx,8
 jb role_next
role_done:
 ret

