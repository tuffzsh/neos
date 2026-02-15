/* Kernel entry - runs at 0x10000 in 32-bit PM. Set stack, call kernel_main. */
.code32
.global start
start:
    mov $0x10, %ax
    mov %ax, %ds
    mov %ax, %es
    mov %ax, %fs
    mov %ax, %gs
    mov %ax, %ss
    mov $0x90000, %esp

    call kernel_main

    cli
1:  hlt
    jmp 1b
