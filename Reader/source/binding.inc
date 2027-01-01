binding:
 mov ecx,links
 xor r9d,r9d
scan_mark:
 cmp ax,[r12+rcx]
 jne skip_mark
 test r9d,r9d
 jnz competing
 mov r9d,ecx
skip_mark:
 add ecx,8
 cmp ecx,links+56
 jb scan_mark
 ret
competing:
 xor r9d,r9d
 ret
