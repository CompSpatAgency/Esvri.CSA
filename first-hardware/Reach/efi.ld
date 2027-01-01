OUTPUT_FORMAT(pei-x86-64)
ENTRY(reach)
SECTIONS
{
  .text __image_base__ + __section_alignment__ : { *(.text) }
  .rdata BLOCK(__section_alignment__) : { *(.rdata) }
  .bss BLOCK(__section_alignment__) : { *(.bss) }
  .reloc BLOCK(__section_alignment__) : { *(.reloc) }
  /DISCARD/ : { *(.note.GNU-stack) }
}
