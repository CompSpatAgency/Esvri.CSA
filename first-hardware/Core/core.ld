OUTPUT_FORMAT(elf64-x86-64)
ENTRY(wake)

PHDRS
{
    reader PT_LOAD FLAGS(5);
    space PT_LOAD FLAGS(6);
}

SECTIONS
{
    . = 0xFFFFFFFF80000000;
    .text : { *(.text) *(.rodata) } :reader
    .bss ALIGN(4096) (NOLOAD) : { *(.bss) } :space
    /DISCARD/ : { *(.comment) *(.note*) *(.eh_frame*) }
}
