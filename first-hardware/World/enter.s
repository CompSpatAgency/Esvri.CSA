.intel_syntax noprefix
.text
.set window,0x100000000
.set worldBase,0x200000000
.set videoBase,0x300000000
.set userSpace,380928
.set userBook,userSpace+101*4096
.set userStack,userBook+17*4096
.set userTop,userStack+4*4096
.set intake,12288
.set result,intake+512
.set kernelTop,348160

# The first pages hold the reader and the world. Each visit gets a fresh stack.
world_entry:
    test eax,eax
    jnz .Lturn
    jmp .LstartTurn
.Lfinished:
    mov eax,1
    mov rdx,[r15+409600+1760]
    int 0x80
    ud2
.Lrefuse:
    xor eax,eax
    mov rdx,[r15+409600+1760]
    int 0x80
    ud2
