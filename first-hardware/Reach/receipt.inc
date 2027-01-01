# RBX points to the single receipt for this invocation.
.equ CONSOLE,    0
.equ STALL,      8
.equ ERROR,     16
.equ DEVICE,    24
.equ SUFFIX,    32
.equ D_END,     40
.equ F_SIZE,    44
.equ SEEN,      48
.equ COMPARED,  52
.equ DIFFERENT, 56
.equ ROW,       60
.equ COL,       64
.equ CLIPPED,   68
.equ LINES,     72
.equ WIDTH,     80
.equ PER_PAGE,  19
.equ CAPACITY,  2*PER_PAGE
.equ WIDE,      LINES+WIDTH*CAPACITY
.equ SPACE,     WIDE+2*WIDTH

# say and line can clobber RAX, RCX, RDX and R8-R11.
.macro say message:vararg
    .pushsection .rdata,"a"
.Ltext\@: .asciz \message
    .popsection
    lea rdx,[rip+.Ltext\@]
    call words
.endm

.macro line message:vararg
    say \message
    call next_line
.endm

# SPACE ends the printable part. Keep the handles out of it.
.equ HANDLE,    3272
.equ IMAGE,     3280
.equ ORIGINAL,  3288
.equ AGREED,    3296
.equ OBSERVED,  3304
.equ BOUND,     3312
.equ ISSUED,    3320
.equ STATE,     3328
.equ OUTCOME,   3336
.equ ANSWER,    3344
.equ SERVICES,  3352
.equ INPUT,     3360
.equ TOTAL,     4096
.equ VOLUME,3624
.equ MINT,3632
