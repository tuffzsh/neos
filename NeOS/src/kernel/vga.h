#ifndef VGA_H
#define VGA_H

#include <stdint.h>

#define VGA_BASE 0xB8000
#define VGA_WIDTH  80
#define VGA_HEIGHT 25
#define VGA_ATTR  0x07

void vga_clear(void);
void vga_putchar(char c);
void vga_puts(const char *s);
void vga_newline(void);

#endif
