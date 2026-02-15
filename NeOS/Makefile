# NeOS C kernel build (32-bit protected mode)
# Requires: i686-elf-gcc, i686-elf-ld, i686-elf-objcopy in PATH

CC = i686-elf-gcc
LD = i686-elf-ld
OBJCOPY = i686-elf-objcopy
CFLAGS = -ffreestanding -O2 -Wall -Wextra -Ikernel -Ikernel/..
LDSCRIPT = kernel/link.ld

KERNEL_SRC = kernel/kernel.c kernel/vga.c kernel/keyboard.c kernel/disk.c kernel/fs.c
KERNEL_OBJ = $(KERNEL_SRC:.c=.o)
ENTRY_OBJ = kernel/entry.o

.PHONY: all clean kernel

all: build/kernel.bin

build/kernel.bin: build/kernel.elf
	$(OBJCOPY) -O binary $< $@

build/kernel.elf: $(ENTRY_OBJ) $(KERNEL_OBJ)
	@mkdir -p build
	$(LD) -T $(LDSCRIPT) -o $@ $^

kernel/entry.o: kernel/entry.S
	$(CC) $(CFLAGS) -c -o $@ $<

kernel/%.o: kernel/%.c
	$(CC) $(CFLAGS) -c -o $@ $<

clean:
	rm -f kernel/*.o build/kernel.elf build/kernel.bin
