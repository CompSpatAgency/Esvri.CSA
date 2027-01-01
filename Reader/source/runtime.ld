SECTIONS
{
    . = __image_base__ + __section_alignment__;
    .text : { *(.text) }
    /* The maker writes the two copies at file offset 0x3400. */
    ASSERT(SIZEOF(.text) == 0x2ff0, "Reader text size changed")
    .data ALIGN(__section_alignment__) : { *(.data) }
    .bss ALIGN(__section_alignment__) : { *(.bss) }
    /DISCARD/ : { *(.note*) *(.comment) }
}
