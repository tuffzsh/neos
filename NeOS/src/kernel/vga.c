#include "vga.h"

static uint16_t *vga = (uint16_t *)VGA_BASE;
static int vga_x, vga_y;

void vga_clear(void) {
    for (int i = 0; i < VGA_WIDTH * VGA_HEIGHT; i++)
        vga[i] = (uint16_t)((VGA_ATTR << 8) | ' ');
    vga_x = vga_y = 0;
}

static void vga_scroll(void) {
    for (int i = 0; i < (VGA_HEIGHT - 1) * VGA_WIDTH; i++)
        vga[i] = vga[i + VGA_WIDTH];
    for (int i = (VGA_HEIGHT - 1) * VGA_WIDTH; i < VGA_HEIGHT * VGA_WIDTH; i++)
        vga[i] = (uint16_t)((VGA_ATTR << 8) | ' ');
    vga_y = VGA_HEIGHT - 1;
    vga_x = 0;
}

void vga_putchar(char c) {
    if (c == '\n') {
        vga_newline();
        return;
    }
    if (c == '\r') {
        vga_x = 0;
        return;
    }
    int idx = vga_y * VGA_WIDTH + vga_x;
    vga[idx] = (uint16_t)((VGA_ATTR << 8) | (uint8_t)c);
    vga_x++;
    if (vga_x >= VGA_WIDTH) {
        vga_x = 0;
        vga_y++;
        if (vga_y >= VGA_HEIGHT)
            vga_scroll();
    }
}

void vga_puts(const char *s) {
    while (*s)
        vga_putchar(*s++);
}

void vga_newline(void) {
    vga_x = 0;
    vga_y++;
    if (vga_y >= VGA_HEIGHT)
        vga_scroll();
}
