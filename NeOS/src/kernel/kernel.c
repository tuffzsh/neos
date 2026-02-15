#include "vga.h"
#include "keyboard.h"
#include "disk.h"
#include "fs.h"
#include <stdint.h>
#include <string.h>

#define LINE_MAX 80
#define PROMPT "NeOS> "

/* Boot drive stored by boot sector at 0x7DFC */
#define BOOT_DRIVE_PTR ((volatile uint8_t *)0x7DFC)

static char line[LINE_MAX];
static int line_len;

static void read_line(void) {
    line_len = 0;
    line[0] = '\0';
    vga_puts(PROMPT);
    for (;;) {
        char c = keyboard_getchar();
        if (c == '\n' || c == '\r') {
            vga_newline();
            return;
        }
        if (c == '\b') {
            if (line_len > 0) {
                line_len--;
                line[line_len] = '\0';
                vga_putchar('\b');
                vga_putchar(' ');
                vga_putchar('\b');
            }
            continue;
        }
        if (line_len < LINE_MAX - 1 && c >= 0x20) {
            line[line_len++] = c;
            line[line_len] = '\0';
            vga_putchar(c);
        }
    }
}

static void skip_spaces(int *i) {
    while (*i < line_len && (line[*i] == ' ' || line[*i] == '\t'))
        (*i)++;
}

static int get_word(int *i, char *out, int max) {
    skip_spaces(i);
    int j = 0;
    while (*i < line_len && line[*i] != ' ' && line[*i] != '\t' && j < max - 1)
        out[j++] = line[(*i)++];
    out[j] = '\0';
    return j;
}

static void to_83(const char *name, char *out) {
    int i = 0, dot = -1;
    for (int k = 0; name[k] && k < 12; k++) {
        if (name[k] == '.') dot = k;
    }
    const char *base = name;
    const char *ext = "";
    if (dot >= 0) {
        ext = name + dot + 1;
        for (i = 0; i < 8 && name[i] != '.'; i++)
            out[i] = (char)((name[i] >= 'a' && name[i] <= 'z') ? name[i] - 32 : name[i]);
    } else {
        for (i = 0; i < 8 && name[i]; i++)
            out[i] = (char)((name[i] >= 'a' && name[i] <= 'z') ? name[i] - 32 : name[i]);
    }
    for (; i < 8; i++) out[i] = ' ';
    for (i = 0; i < 3 && ext[i]; i++)
        out[8 + i] = (char)((ext[i] >= 'a' && ext[i] <= 'z') ? ext[i] - 32 : ext[i]);
    for (; i < 3; i++) out[8 + i] = ' ';
}

static void cmd_help(void) {
    vga_puts("help     - show this\r\n");
    vga_puts("clear    - clear screen\r\n");
    vga_puts("echo     - print text\r\n");
    vga_puts("ls       - list files\r\n");
    vga_puts("cat file - show file\r\n");
    vga_puts("reboot   - reboot\r\n");
}

static void cmd_ls(void) {
    vga_puts("Files:\r\n");
    fs_list();
}

static void cmd_cat(int idx) {
    char name[32];
    if (get_word(&idx, name, sizeof(name)) == 0) {
        vga_puts("cat: usage cat <file>\r\n");
        return;
    }
    char name83[11];
    to_83(name, name83);
    uint16_t start, size;
    if (fs_find(name83, &start, &size) != 0) {
        vga_puts("cat: file not found\r\n");
        return;
    }
    fs_read_file(start, size, vga_putchar);
    vga_newline();
}

static void cmd_echo(int idx) {
    skip_spaces(&idx);
    while (idx < line_len)
        vga_putchar(line[idx++]);
    vga_newline();
}

static int str_eq(const char *a, const char *b) {
    while (*a && *b && *a == *b) { a++; b++; }
    return *a == *b;
}

void kernel_main(void) {
    uint8_t drive = *BOOT_DRIVE_PTR;
    fs_init(drive);

    vga_clear();
    vga_puts("  NeOS (C kernel) 0.2\r\n");
    vga_puts("Type \"help\" for commands.\r\n");

    for (;;) {
        read_line();
        int i = 0;
        char cmd[32];
        if (get_word(&i, cmd, sizeof(cmd)) == 0)
            continue;

        if (str_eq(cmd, "help"))  { cmd_help(); continue; }
        if (str_eq(cmd, "clear")) { vga_clear(); continue; }
        if (str_eq(cmd, "ls"))    { cmd_ls(); continue; }
        if (str_eq(cmd, "cat"))   { cmd_cat(i); continue; }
        if (str_eq(cmd, "echo"))  { cmd_echo(i); continue; }
        if (str_eq(cmd, "reboot")) {
            vga_puts("Rebooting...\r\n");
            for (;;) __asm__ volatile ("hlt");
        }

        vga_puts("Unknown command. Type \"help\".\r\n");
    }
}
