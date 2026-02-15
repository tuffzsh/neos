; NeOS Boot - Load 32-bit kernel to 0x10000, switch to protected mode, jump to kernel
; Boot drive stored at 0x7DFC for kernel

use16
org 0x7C00

start:
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00
    mov [0x7DFC], dl

    ; VGA mode 3 (80x25 text)
    mov ax, 3
    int 0x10

    ; Load kernel to 0x10000 (segment 0x1000, offset 0). Need 128 sectors = 64KB for C kernel
    mov ax, 0x1000
    mov es, ax
    xor bx, bx
    mov ah, 2
    mov al, 128
    mov ch, 0
    mov cl, 2
    mov dh, 0
    mov dl, [0x7DFC]
    int 0x13
    jc halt

    ; Load root sector (16) to 0x90000 for kernel to use
    mov ax, 0x9000
    mov es, ax
    xor bx, bx
    mov ah, 2
    mov al, 1
    mov ch, 0
    mov cl, 17
    mov dh, 0
    mov dl, [0x7DFC]
    int 0x13

    cli
    ; GDT at 0x800 (will set up below)
    mov si, gdt_desc
    lgdt [si]

    ; A20 fast method (may not work on all HW; QEMU is fine)
    in al, 0x92
    or al, 2
    out 0x92, al

    mov eax, cr0
    or eax, 1
    mov cr0, eax

    jmp 0x08:pm_entry

use32
pm_entry:
    mov ax, 0x10
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax
    mov esp, 0x90000

    ; Jump to kernel at 0x10000
    jmp 0x08:0x10000

    cli
    hlt
    jmp $

use16
halt:
    mov si, msg_err
    call print
    cli
    hlt
    jmp halt

print:
    lodsb
    test al, al
    jz .done
    mov ah, 0x0e
    mov bx, 7
    int 0x10
    jmp print
.done:
    ret

msg_err: db 'Boot error.', 13, 10, 0

; GDT (at 0x800). Null, code 0x08, data 0x10
align 8
gdt:
    dq 0
    ; Code: base 0, limit 0xFFFFF, 4K granularity, 32-bit, present, ring 0
    dw 0xFFFF, 0
    db 0, 0x9A, 0xCF, 0
    ; Data: same, R/W
    dw 0xFFFF, 0
    db 0, 0x92, 0xCF, 0
gdt_end:

gdt_desc:
    dw gdt_end - gdt - 1
    dd gdt

times 509 - ($ - $$) db 0
dw 0xAA55
