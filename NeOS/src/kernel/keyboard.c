#include "keyboard.h"
#include "port.h"
#include <stdint.h>

#define KB_DATA  0x60
#define KB_STATUS 0x64

static const char scancode_ascii[] = {
    0, 0, '1', '2', '3', '4', '5', '6', '7', '8', '9', '0', '-', '=', '\b',
    '\t', 'q', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p', '[', ']', '\n', 0,
    'a', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l', ';', '\'', '`', 0, '\\',
    'z', 'x', 'c', 'v', 'b', 'n', 'm', ',', '.', '/', 0, '*', 0, ' '
};
static const char scancode_shift[] = {
    0, 0, '!', '@', '#', '$', '%', '^', '&', '*', '(', ')', '_', '+', '\b',
    '\t', 'Q', 'W', 'E', 'R', 'T', 'Y', 'U', 'I', 'O', 'P', '{', '}', '\n', 0,
    'A', 'S', 'D', 'F', 'G', 'H', 'J', 'K', 'L', ':', '"', '~', 0, '|',
    'Z', 'X', 'C', 'V', 'B', 'N', 'M', '<', '>', '?', 0, '*', 0, ' '
};

uint8_t keyboard_get_scancode(void) {
    while (!(inb(KB_STATUS) & 1))
        ;
    return inb(KB_DATA);
}

static int shift_down;

char keyboard_getchar(void) {
    for (;;) {
        uint8_t sc = keyboard_get_scancode();
        if (sc & 0x80) {
            if (sc == 0xAA || sc == 0xB6)
                shift_down = 0;
            continue;
        }
        if (sc == 0x2A || sc == 0x36) {
            shift_down = 1;
            continue;
        }
        if (sc < sizeof(scancode_ascii)) {
            char c = shift_down ? scancode_shift[sc] : scancode_ascii[sc];
            if (c)
                return c;
        }
    }
}
