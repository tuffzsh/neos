ENTRY(start)
SECTIONS
{
    . = 0x10000;
    .text : AT(0x10000) {
        *(.text)
    }
    .rodata : {
        *(.rodata*)
    }
    .data : {
        *(.data)
    }
    .bss : {
        __bss_start = .;
        *(.bss)
        *(COMMON)
        __bss_end = .;
        __heap_start = .;
    }
}
