; NeOS Boot Sector - Loads kernel from sector 1 and jumps to it
; Loads to 0x07e0:0 (right after boot at 0x7c00)

use16
org 0x7C00

start:
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00
    mov [0x7DFC], dl       ; pass boot drive to kernel (fixed addr)

    ; Load kernel: start sector = 1, count = 63, dest = 0x07e0:0
    mov ax, 0x07e0
    mov es, ax
    xor bx, bx
    mov ah, 2          ; read sectors
    mov al, 63         ; sector count
    mov ch, 0
    mov cl, 2          ; sector 2 (1-based)
    mov dh, 0
    mov dl, [0x7DFC]
    int 0x13
    jc halt            ; on error, halt

    ; Jump to kernel
    jmp 0x07e0:0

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

; Boot signature (boot drive at 0x7DFC for kernel)
times 509 - ($ - $$) db 0
boot_drive_at_7DFC: db 0
dw 0xAA55
