#ifndef KEYBOARD_H
#define KEYBOARD_H

/* Get one key (scancode). Blocks. Returns 0 for release, scancode for press. */
uint8_t keyboard_get_scancode(void);
/* Get ASCII char. Blocks. Handles shift. */
char keyboard_getchar(void);

#endif
