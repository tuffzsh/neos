; NeOS Kernel - Simple shell with basic commands and minimal filesystem
; Real mode, runs at 0x07e0:0

use16
org 0

    ; Setup segments
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7c00

    ; Get boot drive from location set by boot sector
    mov dl, [0x7DFC]
    mov [boot_drive], dl

    call clear_screen
    mov si, banner
    call print_crlf
    call print
    call print_crlf
    mov si, hint
    call print
    call print_crlf

shell_loop:
    mov si, prompt
    call print
    mov di, line_buf
    call read_line
    call trim_line
    mov si, line_buf
    call skip_spaces
    cmp byte [si], 0
    je shell_loop
    call parse_cmd
    jmp shell_loop

; ---- Commands ----
parse_cmd:
    mov di, line_buf
    mov bx, si
.next:
    lodsb
    cmp al, ' '
    je .got_cmd
    cmp al, 0
    je .got_cmd
    stosb
    jmp .next
.got_cmd:
    xor al, al
    stosb
    mov si, bx
    ; Compare with command table
    mov di, cmd_help
    call strcmp
    jc do_help
    mov di, cmd_clear
    call strcmp
    jc do_clear
    mov di, cmd_echo
    call strcmp
    jc do_echo
    mov di, cmd_reboot
    call strcmp
    jc do_reboot
    mov di, cmd_ls
    call strcmp
    jc do_ls
    mov di, cmd_install
    call strcmp
    jc do_install
    mov di, cmd_date
    call strcmp
    jc do_date
    mov di, cmd_time
    call strcmp
    jc do_time
    mov di, cmd_uname
    call strcmp
    jc do_uname
    mov di, cmd_whoami
    call strcmp
    jc do_whoami
    mov di, cmd_hostname
    call strcmp
    jc do_hostname
    mov di, cmd_pwd
    call strcmp
    jc do_pwd
    mov di, cmd_id
    call strcmp
    jc do_id
    mov di, cmd_cat
    call strcmp
    jc do_cat
    mov di, cmd_exit
    call strcmp
    jc do_exit
    mov di, cmd_env
    call strcmp
    jc do_env
    mov di, cmd_yes
    call strcmp
    jc do_yes
    mov di, cmd_true
    call strcmp
    jc do_true
    mov di, cmd_false
    call strcmp
    jc do_false
    mov di, cmd_seq
    call strcmp
    jc do_seq
    mov di, cmd_pkg
    call strcmp
    jc do_pkg
    mov si, err_unknown
    call print_crlf
    call print
    call print_crlf
    ret

do_help:
    mov si, help_txt
    call print_crlf
    call print
    call print_crlf
    ret

do_clear:
    call clear_screen
    ret

do_echo:
    call skip_spaces
    call print_crlf
    call print
    call print_crlf
    ret

do_reboot:
    mov si, msg_reboot
    call print_crlf
    call print
    call print_crlf
    mov ax, 0
    int 0x19

do_ls:
    call print_crlf
    mov si, msg_files
    call print
    call fs_read_root
    ret

do_install:
    call install_guided
    ret

do_date:
    call print_crlf
    mov ah, 0x04
    int 0x1a
    jc .no_rtc
    ; CX=year, DH=month, DL=day (BCD)
    mov al, dh
    call print_bcd_byte
    mov al, '/'
    call print_char
    mov al, dl
    call print_bcd_byte
    mov al, '/'
    call print_char
    mov ax, cx
    xchg al, ah
    call print_bcd_byte
    mov al, ah
    call print_bcd_byte
    call print_crlf
    ret
.no_rtc:
    mov si, msg_no_rtc
    call print
    call print_crlf
    ret

do_time:
    call print_crlf
    mov ah, 0x02
    int 0x1a
    jc .no_rtc
    ; CH=hour, CL=min, DH=sec (BCD)
    mov al, ch
    call print_bcd_byte
    mov al, ':'
    call print_char
    mov al, cl
    call print_bcd_byte
    mov al, ':'
    call print_char
    mov al, dh
    call print_bcd_byte
    call print_crlf
    ret
.no_rtc:
    mov si, msg_no_rtc
    call print
    call print_crlf
    ret

do_uname:
    call print_crlf
    mov si, uname_txt
    call print
    call print_crlf
    ret

do_whoami:
    call print_crlf
    mov si, whoami_txt
    call print
    call print_crlf
    ret

do_hostname:
    call print_crlf
    mov si, hostname_txt
    call print
    call print_crlf
    ret

do_pwd:
    call print_crlf
    mov si, pwd_txt
    call print
    call print_crlf
    ret

do_id:
    call print_crlf
    mov si, id_txt
    call print
    call print_crlf
    ret

do_cat:
    call skip_spaces
    cmp byte [si], 0
    jne .has_arg
    mov si, err_cat_usage
    call print_crlf
    call print
    call print_crlf
    ret
.has_arg:
    call parse_filename_to_11
    call fs_find_file
    jc .not_found
    call fs_read_file_content
    call print_crlf
    ret
.not_found:
    mov si, err_cat_notfound
    call print_crlf
    call print
    call print_crlf
    ret

do_exit:
    mov si, msg_exit
    call print_crlf
    call print
    call print_crlf
    ret

do_env:
    call print_crlf
    mov si, env_txt
    call print
    call print_crlf
    ret

do_yes:
    call skip_spaces
    cmp byte [si], 0
    jne .has_arg
    mov word [yes_str_ptr], yes_default
    jmp .do_repeat
.has_arg:
    mov [yes_str_ptr], si
.do_repeat:
    call print_crlf
    mov cx, 10
.repeat:
    push cx
    mov si, [yes_str_ptr]
    cmp byte [si], 0
    jz .repeat_done
    call print
    call print_crlf
.repeat_done:
    pop cx
    loop .repeat
    ret

do_true:
    ret

do_false:
    mov si, msg_false
    call print_crlf
    call print
    call print_crlf
    ret

do_seq:
    call skip_spaces
    cmp byte [si], 0
    je .usage
    call parse_number
    mov [seq_first], ax
    call skip_spaces
    cmp byte [si], 0
    je .one_num
    call parse_number
    mov bx, [seq_first]
    mov [seq_start], bx
    mov [seq_end], ax
    mov ax, [seq_start]
    mov cx, [seq_end]
    cmp ax, cx
    jle .do_seq_loop
    xchg ax, cx
    mov [seq_start], ax
    mov [seq_end], cx
.do_seq_loop:
    mov ax, [seq_start]
    mov cx, [seq_end]
.seq_loop:
    mov ax, [seq_start]
    call print_dec
    call print_crlf
    inc word [seq_start]
    mov ax, [seq_start]
    cmp ax, [seq_end]
    jle .seq_loop
    ret
.one_num:
    mov cx, [seq_first]
    cmp cx, 0
    jle .usage
    mov ax, 1
.seq_loop1:
    call print_dec
    call print_crlf
    inc ax
    cmp ax, cx
    jle .seq_loop1
    ret
.usage:
    mov si, err_seq_usage
    call print_crlf
    call print
    call print_crlf
    ret

; ---- Package manager (real) ----
; pkg install <name>  - install name.PKG from disk
; pkg list            - list installed files
; pkg remove <name>   - remove file from root
do_pkg:
    call skip_spaces
.skip_cmd:
    lodsb
    cmp al, 0
    je .usage
    cmp al, ' '
    je .after_cmd
    cmp al, 9
    je .after_cmd
    jmp .skip_cmd
.after_cmd:
    call skip_spaces
    cmp byte [si], 0
    je .usage
    mov di, pkg_install_str
    call strcmp
    jc .do_install
    mov di, pkg_list_str
    call strcmp
    jc .do_list
    mov di, pkg_remove_str
    call strcmp
    jc .do_remove
.usage:
    mov si, pkg_usage
    call print_crlf
    call print
    call print_crlf
    ret
.do_list:
    call print_crlf
    mov si, msg_files
    call print
    call fs_read_root
    ret
.do_install:
    call skip_spaces
    cmp byte [si], 0
    je .usage
    call parse_filename_to_11
    ; filename_11buf has name; we need "NAME    PKG" - replace ext with PKG
    push si
    mov di, filename_11buf
    add di, 8
    mov al, 'P'
    stosb
    mov al, 'K'
    stosb
    mov al, 'G'
    stosb
    pop si
    call fs_find_file
    jc .pkg_not_found
    ; pkg file: [fs_found_start], [fs_found_size]. Read first sector to 0x8000
    mov bx, [fs_found_start]
    call fs_read_sector_lba
    mov al, [es:0]
    xor ah, ah
    mov [pkg_count], ax
    cmp al, 0
    je .pkg_done
    cmp al, 33
    ja .pkg_invalid
    mov cx, ax
.pkg_loop:
    push cx
    ; Entry at 0x8000 + 1 + (pkg_count - cx)*15. base = 1 + (pkg_count-cx)*15
    mov ax, [pkg_count]
    sub ax, cx
    mov bx, 15
    mul bx
    add ax, 1
    mov si, ax
    ; Copy 11-char name from ES:SI to pkg_entry_name (DS)
    push cx
    mov di, pkg_entry_name
    mov cx, 11
.copy_name:
    mov al, [es:si]
    mov [di], al
    inc si
    inc di
    loop .copy_name
    mov ax, [es:si]
    mov [pkg_entry_start], ax
    mov ax, [es:si+2]
    mov [pkg_entry_size], ax
    pop cx
    ; Copy pkg_entry_name to filename_11buf for fs_alloc_file
    push si
    mov si, pkg_entry_name
    mov di, filename_11buf
    mov cx, 11
    rep movsb
    pop si
    mov si, filename_11buf
    mov cx, [pkg_entry_size]
    call fs_alloc_file
    jc .pkg_no_slot
    ; Copy sectors: from pkg_start+1+pkg_entry_start, to fs_allocated_start, count pkg_entry_size
    mov ax, [fs_found_start]
    add ax, 1
    add ax, [pkg_entry_start]
    mov [copy_from], ax
    mov ax, [fs_allocated_start]
    mov [copy_to], ax
    mov cx, [pkg_entry_size]
    call copy_sectors
    pop cx
    dec cx
    jnz .pkg_loop
.pkg_done:
    mov si, pkg_installed_ok
    call print_crlf
    call print
    call print_crlf
    ret
.pkg_not_found:
    mov si, pkg_not_found_msg
    call print_crlf
    call print
    call print_crlf
    ret
.pkg_invalid:
.pkg_no_slot:
    mov si, pkg_error_msg
    call print_crlf
    call print
    call print_crlf
    pop cx
    ret
.do_remove:
    call skip_spaces
    cmp byte [si], 0
    je .usage
    call parse_filename_to_11
    call fs_remove_file
    jc .remove_not_found
    mov si, pkg_removed_ok
    call print_crlf
    call print
    call print_crlf
    ret
.remove_not_found:
    mov si, pkg_not_found_msg
    call print_crlf
    call print
    call print_crlf
    ret

; Remove file by name (filename_11buf). Zero its dir entry. CF=1 if not found
fs_remove_file:
    call fs_read_root_buf
    mov di, 16
    mov cx, 31
.entry:
    mov al, [es:di]
    test al, al
    jz .next
    push di
    push cx
    mov si, filename_11buf
    mov cx, 11
.cmp_loop:
    mov al, [es:di]
    mov ah, [si]
    cmp al, ah
    jne .nomatch
    inc di
    inc si
    loop .cmp_loop
    pop cx
    pop di
    ; Zero 16 bytes at di
    mov cx, 16
    xor al, al
.zero_loop:
    mov [es:di], al
    inc di
    loop .zero_loop
    mov bx, 0x0800
    mov es, bx
    xor bx, bx
    mov ah, 3
    mov al, 1
    mov ch, 0
    mov cl, 17
    mov dh, 0
    mov dl, [boot_drive]
    int 0x13
    clc
    ret
.nomatch:
    pop cx
    pop di
.next:
    add di, 16
    loop .entry
    stc
    ret

; ---- Install (guided) ----
install_guided:
    pusha
    mov si, inst_welcome
    call print_crlf
    call print
    call print_crlf
.step1:
    mov si, inst_format
    call print
    call read_key_yn
    cmp al, 'y'
    je .do_format
    cmp al, 'Y'
    je .do_format
    mov si, inst_skip
    call print_crlf
    call print
    call print_crlf
    jmp .done
.do_format:
    call fs_format
    mov si, inst_formatted
    call print_crlf
    call print
    call print_crlf
.step2:
    mov si, inst_sysfiles
    call print
    call read_key_yn
    cmp al, 'y'
    je .do_sysfiles
    cmp al, 'Y'
    je .do_sysfiles
    jmp .step3
.do_sysfiles:
    call fs_create_system_files
    mov si, inst_created
    call print_crlf
    call print
    call print_crlf
.step3:
    mov si, inst_done
    call print
    call print_crlf
.done:
    popa
    ret

read_key_yn:
    xor ah, ah
    int 0x16
    mov ah, 0x0e
    mov bx, 7
    int 0x10
    cmp al, 13
    je .ret
    cmp al, 10
    je .ret
    ret
.ret:
    mov al, 'n'
    ret

; ---- Simple filesystem ----
; Sector 16 = root dir: entry 0 = superblock (byte 0=0x01, bytes 11-12=next_free_sector), entries 1-31 = files (16 bytes each: 11 name + 2 start + 2 size + 1)
; Sector 17+ = file data
FS_ROOT_SECTOR equ 16
FS_DATA_START equ 17

fs_format:
    mov ax, 0x0800
    mov es, ax
    xor bx, bx
    mov cx, 512
.clr:
    mov byte [es:bx], 0
    inc bx
    loop .clr
    mov byte [es:0], 0x01
    mov word [es:11], FS_DATA_START
    xor bx, bx
    mov ah, 3
    mov al, 1
    mov ch, 0
    mov cl, FS_ROOT_SECTOR + 1
    mov dh, 0
    mov dl, [boot_drive]
    int 0x13
    ret

; Read one sector from LBA in BX to 0x8000 (CHS for 18 sect/track, 2 heads)
fs_read_sector_lba:
    mov ax, bx
    xor dx, dx
    mov cx, 18
    div cx
    mov cl, dl
    add cl, 1
    mov bx, ax
    xor dx, dx
    mov di, 2
    div di
    mov dh, dl
    mov ch, al
    mov bx, 0x0800
    mov es, bx
    xor bx, bx
    mov dl, [boot_drive]
    mov ah, 2
    mov al, 1
    int 0x13
    ret

; Write one sector from 0x8000 to LBA in BX (CHS for 18 sect/track, 2 heads)
fs_write_sector_lba:
    mov ax, bx
    xor dx, dx
    mov cx, 18
    div cx
    mov cl, dl
    add cl, 1
    mov bx, ax
    xor dx, dx
    mov di, 2
    div di
    mov dh, dl
    mov ch, al
    mov bx, 0x0800
    mov es, bx
    xor bx, bx
    mov dl, [boot_drive]
    mov ah, 3
    mov al, 1
    int 0x13
    ret

fs_create_system_files:
    ; Write README content to sector 17
    pusha
    mov ax, 0x0800
    mov es, ax
    xor di, di
    mov cx, 512
    mov al, 0
    rep stosb
    mov si, content_readme
    mov di, 0
.copy_r:
    lodsb
    test al, al
    jz .done_r
    mov [es:di], al
    inc di
    jmp .copy_r
.done_r:
    mov bx, FS_DATA_START
    call fs_write_sector_lba
    ; Write WELCOME content to sector 18
    mov ax, 0x0800
    mov es, ax
    xor di, di
    mov cx, 512
    xor al, al
    rep stosb
    mov si, content_welcome
    xor di, di
.copy_w:
    lodsb
    test al, al
    jz .done_w
    mov [es:di], al
    inc di
    jmp .copy_w
.done_w:
    mov bx, FS_DATA_START + 1
    call fs_write_sector_lba
    xor ax, ax
    mov es, ax
    popa
    ; Add directory entries
    mov si, fname_readme
    mov ax, FS_DATA_START
    mov cx, 1
    call fs_add_entry
    mov si, fname_welcome
    mov ax, FS_DATA_START + 1
    mov cx, 1
    call fs_add_entry
    ret

fs_add_entry:
    ; SI = 11-char name, AX = start sector, CX = size sectors
    mov [.start_sec], ax
    mov [.size_sec], cx
    mov [.name_ptr], si
    call fs_read_root_buf
    mov di, 16
.find_slot:
    cmp di, 512
    jae .full
    mov al, [es:di]
    test al, al
    jz .slot_found
    add di, 16
    jmp .find_slot
.slot_found:
    mov si, [.name_ptr]
    mov cx, 11
    rep movsb
    mov ax, [.start_sec]
    stosw
    mov ax, [.size_sec]
    stosw
    mov byte [es:di], 0
    ; Update next_free if this file extends past it
    mov ax, [.start_sec]
    add ax, [.size_sec]
    cmp ax, [es:11]
    jbe .write_back
    mov [es:11], ax
.write_back:
    mov bx, 0x0800
    mov es, bx
    xor bx, bx
    mov ah, 3
    mov al, 1
    mov ch, 0
    mov cl, FS_ROOT_SECTOR + 1
    mov dh, 0
    mov dl, [boot_drive]
    int 0x13
    ret
.full:
    ret
.start_sec: dw 0
.size_sec:  dw 0
.name_ptr:  dw 0

; Allocate file: SI=11-char name, CX=size sectors. CF=0 ok, [fs_allocated_start]=start; CF=1 no slot/full
fs_alloc_file:
    mov [.size_sec], cx
    mov [.name_ptr], si
    call fs_read_root_buf
    mov ax, [es:11]
    mov [fs_allocated_start], ax
    mov di, 16
.find_slot:
    cmp di, 512
    jae .full
    mov al, [es:di]
    test al, al
    jz .slot_found
    add di, 16
    jmp .find_slot
.slot_found:
    mov si, [.name_ptr]
    mov cx, 11
    rep movsb
    mov ax, [fs_allocated_start]
    stosw
    mov ax, [.size_sec]
    stosw
    mov byte [es:di], 0
    mov ax, [fs_allocated_start]
    add ax, [.size_sec]
    mov [es:11], ax
    mov bx, 0x0800
    mov es, bx
    xor bx, bx
    mov ah, 3
    mov al, 1
    mov ch, 0
    mov cl, FS_ROOT_SECTOR + 1
    mov dh, 0
    mov dl, [boot_drive]
    int 0x13
    clc
    ret
.full:
    stc
    ret
.size_sec: dw 0
.name_ptr:  dw 0

; Copy CX sectors from [copy_from] LBA to [copy_to] LBA (via 0x8000)
copy_sectors:
    jcxz .done
    push cx
    mov bx, [copy_from]
    call fs_read_sector_lba
    mov bx, [copy_to]
    call fs_write_sector_lba
    inc word [copy_from]
    inc word [copy_to]
    pop cx
    dec cx
    jmp copy_sectors
.done:
    ret

fs_read_root_buf:
    mov ah, 2
    mov al, 1
    mov ch, 0
    mov cl, FS_ROOT_SECTOR + 1
    mov dh, 0
    mov dl, [boot_drive]
    mov bx, 0x0800
    mov es, bx
    xor bx, bx
    int 0x13
    ret

fs_read_root:
    call fs_read_root_buf
    mov di, 16
    mov cx, 31
.entry:
    push cx
    mov al, [es:di]
    test al, al
    jz .next
    push di
    mov cx, 11
.print_name:
    mov al, [es:di]
    cmp al, ' '
    je .skip_trail
    mov ah, 0x0e
    mov bx, 7
    int 0x10
.skip_trail:
    inc di
    loop .print_name
    mov al, ' '
    mov ah, 0x0e
    int 0x10
    pop di
    add di, 13
    mov ax, [es:di]
    call print_dec
    mov si, msg_bytes
    call print
    call print_crlf
    pop cx
    add di, 3
    loop .entry
    ret
.next:
    pop cx
    add di, 16
    loop .entry
    ret

; Find file by 11-char name (in filename_11buf). CF=1 not found, CF=0 found with [fs_found_start],[fs_found_size]
fs_find_file:
    call fs_read_root_buf
    mov di, 16
    mov cx, 31
.entry:
    mov al, [es:di]
    test al, al
    jz .next
    push di
    push cx
    mov si, filename_11buf
    mov cx, 11
.cmp_loop:
    mov al, [es:di]
    mov ah, [si]
    cmp al, ah
    jne .nomatch
    inc di
    inc si
    loop .cmp_loop
    pop cx
    pop di
    add di, 11
    mov ax, [es:di]
    mov [fs_found_start], ax
    add di, 2
    mov ax, [es:di]
    mov [fs_found_size], ax
    clc
    ret
.nomatch:
    pop cx
    pop di
.next:
    add di, 16
    loop .entry
    stc
    ret

; Read file content (after fs_find_file). Sectors to 0x8000, print as ASCII
; 1.44MB floppy: 18 sectors/track, 2 heads. LBA -> CHS: sec=(LBA mod 18)+1, head=(LBA/18) mod 2, cyl=LBA/36
fs_read_file_content:
    mov cx, [fs_found_size]
    mov bx, [fs_found_start]
.read_sec:
    jcxz .done
    push cx
    push bx
    ; LBA in BX -> CHS
    mov ax, bx
    xor dx, dx
    mov cx, 18
    div cx
    ; AX = LBA/18, DX = LBA%18. Sector 1-based = DL+1
    mov cl, dl
    add cl, 1
    ; Head = AX mod 2, Cyl = AX/2
    mov bx, ax
    mov ax, bx
    xor dx, dx
    mov di, 2
    div di
    mov dh, dl
    mov ch, al
    mov bx, 0x0800
    mov es, bx
    xor bx, bx
    mov dl, [boot_drive]
    mov ah, 2
    mov al, 1
    int 0x13
    pop bx
    pop cx
    ; Print 512 bytes from 0x8000 (ES already 0x0800), stop at 0
    push cx
    push bx
    mov cx, 512
    xor si, si
.print_loop:
    mov al, [es:si]
    inc si
    test al, al
    jz .print_done
    cmp al, 13
    je .print_loop
    cmp al, 10
    je .print_nl
    cmp al, 20h
    jb .print_loop
    cmp al, 7eh
    ja .print_loop
    mov ah, 0x0e
    mov bx, 7
    int 0x10
    jmp .print_loop
.print_nl:
    push si
    push cx
    call print_crlf
    pop cx
    pop si
    jmp .print_loop
.print_done:
    pop bx
    pop cx
    inc bx
    dec cx
    jmp .read_sec
.done:
    ret

; Parse decimal number from SI, return in AX, advance SI
parse_number:
    xor ax, ax
    xor cx, cx
.loop:
    mov cl, [si]
    cmp cl, '0'
    jb .done
    cmp cl, '9'
    ja .done
    inc si
    mov bx, 10
    mul bx
    sub cl, '0'
    add ax, cx
    jmp .loop
.done:
    ret

; Parse next word from SI into filename_11buf as 8.3 uppercase (pad with spaces)
parse_filename_to_11:
    pusha
    mov di, filename_11buf
    mov cx, 11
    mov al, ' '
    rep stosb
    mov di, filename_11buf
    mov cx, 8
.name_loop:
    lodsb
    cmp al, ' '
    je .name_done
    cmp al, 9
    je .name_done
    cmp al, 0
    je .name_done
    cmp al, '.'
    je .ext_part
    cmp al, 'a'
    jb .name_ok
    cmp al, 'z'
    ja .name_ok
    sub al, 32
.name_ok:
    stosb
    dec cx
    jnz .name_loop
.name_skip:
    lodsb
    cmp al, ' '
    je .name_done
    cmp al, 9
    je .name_done
    cmp al, 0
    je .name_done
    cmp al, '.'
    jne .name_skip
.ext_part:
    add di, cx
    mov cx, 3
.ext_loop:
    lodsb
    cmp al, ' '
    je .ext_done
    cmp al, 9
    je .ext_done
    cmp al, 0
    je .ext_done
    cmp al, 'a'
    jb .ext_ok
    cmp al, 'z'
    ja .ext_ok
    sub al, 32
.ext_ok:
    stosb
    dec cx
    jnz .ext_loop
.ext_done:
    popa
    ret
.name_done:
    add di, cx
    popa
    ret

print_bcd_byte:
    push ax
    shr al, 4
    add al, '0'
    mov ah, 0x0e
    mov bx, 7
    int 0x10
    pop ax
    and al, 0x0f
    add al, '0'
    mov ah, 0x0e
    int 0x10
    ret

print_char:
    mov ah, 0x0e
    mov bx, 7
    int 0x10
    ret

; ---- I/O ----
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

print_crlf:
    mov si, crlf
    call print
    ret

skip_spaces:
    lodsb
    cmp al, ' '
    je skip_spaces
    cmp al, 9
    je skip_spaces
    dec si
    ret

read_line:
    mov cx, 78
.loop:
    xor ah, ah
    int 0x16
    cmp al, 13
    je .enter
    cmp al, 10
    je .enter
    cmp al, 8
    je .backspace
    cmp cx, 0
    jz .loop
    stosb
    mov ah, 0x0e
    mov bx, 7
    int 0x10
    dec cx
    jmp .loop
.backspace:
    cmp di, line_buf
    jbe .loop
    dec di
    inc cx
    mov ax, 0x0e08
    mov bx, 7
    int 0x10
    mov ax, 0x0e20
    int 0x10
    mov ax, 0x0e08
    int 0x10
    jmp .loop
.enter:
    xor al, al
    stosb
    mov ax, 0x0e0d
    mov bx, 7
    int 0x10
    mov ax, 0x0e0a
    int 0x10
    ret

trim_line:
    mov si, line_buf
    mov di, line_buf
.trim_lead:
    lodsb
    cmp al, ' '
    je .trim_lead
    cmp al, 9
    je .trim_lead
    cmp al, 0
    je .empty
    dec si
.copy:
    lodsb
    stosb
    test al, al
    jnz .copy
    mov di, line_buf
    dec di
.trim_trail:
    inc di
    cmp byte [di], 0
    jne .trim_trail
.trail_loop:
    dec di
    cmp di, line_buf
    jb .done
    cmp byte [di], ' '
    je .zero
    cmp byte [di], 9
    je .zero
    inc di
    mov byte [di], 0
    ret
.zero:
    mov byte [di], 0
    jmp .trail_loop
.empty:
    mov byte [line_buf], 0
.done:
    ret

clear_screen:
    mov ax, 3
    int 0x10
    ret

strcmp:
    push si
    push di
.loop:
    mov al, [si]
    mov ah, [di]
    cmp al, ah
    jne .neq
    test al, al
    jz .eq
    inc si
    inc di
    jmp .loop
.neq:
    clc
    pop di
    pop si
    ret
.eq:
    stc
    pop di
    pop si
    ret

; Print word in AX as decimal
print_dec:
    pusha
    mov bx, 10
    mov cx, 0
.div:
    xor dx, dx
    div bx
    push dx
    inc cx
    test ax, ax
    jnz .div
.put:
    pop ax
    add al, '0'
    mov ah, 0x0e
    mov bx, 7
    int 0x10
    loop .put
    popa
    ret

; ---- Data ----
banner:   db '  NeOS 0.1 - Simple OS (FASM)', 13, 10, 0
hint:     db 'Type "help" for commands.', 13, 10, 0
prompt:   db 'NeOS> ', 0
crlf:     db 13, 10, 0
err_unknown:   db 'Unknown command. Type "help".', 0
msg_reboot:    db 'Rebooting...', 0
msg_files:     db 'Files:', 13, 10, 0
msg_bytes:     db ' sectors', 0
msg_no_rtc:    db 'No RTC', 0
msg_exit:      db 'Use reboot to leave.', 0
msg_false:     db 'false', 0
err_cat_usage: db 'cat: usage: cat <file>', 0
err_cat_notfound: db 'cat: file not found', 0
err_seq_usage: db 'seq: usage: seq [last] or seq first last', 0
yes_default:   db 'y', 0
uname_txt:     db 'NeOS 0.1 i8086', 0
whoami_txt:    db 'root', 0
hostname_txt:  db 'neos', 0
pwd_txt:       db '/', 0
id_txt:        db 'uid=0(root)', 0
env_txt:       db 'USER=root', 13, 10, 'HOME=/', 13, 10, 'SHELL=NeOS', 13, 10, 'HOSTNAME=neos', 13, 10, 0

cmd_help:    db 'help', 0
cmd_clear:   db 'clear', 0
cmd_echo:    db 'echo', 0
cmd_reboot:  db 'reboot', 0
cmd_ls:      db 'ls', 0
cmd_install: db 'install', 0
cmd_date:    db 'date', 0
cmd_time:    db 'time', 0
cmd_uname:   db 'uname', 0
cmd_whoami:  db 'whoami', 0
cmd_hostname: db 'hostname', 0
cmd_pwd:     db 'pwd', 0
cmd_id:      db 'id', 0
cmd_cat:     db 'cat', 0
cmd_exit:    db 'exit', 0
cmd_env:     db 'env', 0
cmd_yes:     db 'yes', 0
cmd_true:    db 'true', 0
cmd_false:   db 'false', 0
cmd_seq:     db 'seq', 0
cmd_pkg:     db 'pkg', 0
pkg_install_str: db 'install', 0
pkg_list_str:     db 'list', 0
pkg_remove_str:   db 'remove', 0
pkg_usage:   db 'pkg install <name> | pkg list | pkg remove <file>', 0
pkg_not_found_msg: db 'pkg: package or file not found', 0
pkg_error_msg:    db 'pkg: install failed', 0
pkg_installed_ok: db 'Installed.', 0
pkg_removed_ok:   db 'Removed.', 0

inst_welcome:  db '=== NeOS Installation ===', 13, 10, 0
inst_format:   db 'Format filesystem? (y/n): ', 0
inst_skip:     db 'Skipped.', 0
inst_formatted: db 'Filesystem formatted.', 0
inst_sysfiles:  db 'Create system files? (y/n): ', 0
inst_created:   db 'System files created.', 0
inst_done:     db 'Installation complete.', 0

help_txt: db 'help     - show this', 13, 10
          db 'clear    - clear screen', 13, 10
          db 'echo     - print text', 13, 10
          db 'date     - show date', 13, 10
          db 'time     - show time', 13, 10
          db 'reboot   - reboot', 13, 10
          db 'ls       - list files', 13, 10
          db 'cat      - show file', 13, 10
          db 'install  - guided install', 13, 10
          db 'uname    - system info', 13, 10
          db 'whoami   - current user', 13, 10
          db 'hostname - host name', 13, 10
          db 'pwd      - working dir', 13, 10
          db 'id       - user id', 13, 10
          db 'exit     - message', 13, 10
          db 'env      - environment', 13, 10
          db 'yes      - repeat line', 13, 10
          db 'true     - do nothing', 13, 10
          db 'false    - print false', 13, 10
          db 'seq      - number sequence', 13, 10
          db 'pkg      - package manager (install/list/remove)', 13, 10, 0

fname_readme:  db 'README  TXT'
fname_welcome: db 'WELCOME TXT'
content_readme:  db 'NeOS - A simple OS (FASM)', 13, 10, 'Type "help" for commands.', 13, 10, 0
content_welcome: db 'Welcome to NeOS!', 13, 10, 0

boot_drive:   db 0
line_buf:     times 80 db 0
filename_11buf: times 12 db 0
fs_found_start: dw 0
fs_found_size:   dw 0
fs_allocated_start: dw 0
copy_from:   dw 0
copy_to:     dw 0
pkg_count:   dw 0
pkg_entry_name: times 12 db 0
pkg_entry_start: dw 0
pkg_entry_size:  dw 0
seq_first:   dw 0
seq_start:   dw 0
seq_end:     dw 0
yes_str_ptr: dw 0
