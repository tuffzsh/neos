#include "fs.h"
#include "disk.h"
#include "vga.h"
#include <stddef.h>

extern void *memcpy(void *, const void *, size_t);
extern void *memset(void *, int, size_t);

static uint8_t boot_drive;
static uint8_t root_buf[512];
static int root_dirty;

static void read_sector(uint32_t lba, void *buf) {
    if (lba == FS_ROOT_SECTOR) {
        memcpy(buf, ROOT_CACHE, 512);
        return;
    }
    disk_read_sector(boot_drive, lba, buf);
}

static void write_sector(uint32_t lba, const void *buf) {
    if (lba == FS_ROOT_SECTOR) {
        memcpy(ROOT_CACHE, buf, 512);
        root_dirty = 1;
    }
    (void)lba;
    (void)buf;
}

static uint16_t get_next_free(void) {
    uint8_t *p = root_buf;
    return (uint16_t)p[11] | ((uint16_t)p[12] << 8);
}

static void set_next_free(uint16_t v) {
    root_buf[11] = (uint8_t)v;
    root_buf[12] = (uint8_t)(v >> 8);
}

void fs_init(uint8_t drive) {
    boot_drive = drive;
    memcpy(root_buf, ROOT_CACHE, 512);
    root_dirty = 0;
}

void fs_list(void) {
    for (int i = 16; i < 512; i += ENTRY_SIZE) {
        dir_entry_t *e = (dir_entry_t *)&root_buf[i];
        if (e->name[0] == 0)
            continue;
        if (e->name[0] == 0x01)
            continue;
        for (int j = 0; j < NAME_SIZE; j++) {
            char c = e->name[j];
            if (c == ' ')
                continue;
            vga_putchar(c);
        }
        vga_putchar(' ');
        uint16_t n = e->size_sec;
        if (n >= 100) vga_putchar('0' + n / 100);
        if (n >= 10)  vga_putchar('0' + (n / 10) % 10);
        vga_putchar('0' + n % 10);
        vga_puts(" sectors\r\n");
    }
}

static int name_match(const char *a, const char *b) {
    for (int i = 0; i < NAME_SIZE; i++)
        if (a[i] != b[i])
            return 0;
    return 1;
}

int fs_find(const char *name_11, uint16_t *start_sec, uint16_t *size_sec) {
    for (int i = 16; i < 512; i += ENTRY_SIZE) {
        dir_entry_t *e = (dir_entry_t *)&root_buf[i];
        if (e->name[0] == 0)
            continue;
        if (e->name[0] == 0x01)
            continue;
        if (name_match(e->name, name_11)) {
            *start_sec = e->start_sec;
            *size_sec = e->size_sec;
            return 0;
        }
    }
    return -1;
}

int fs_read_file(uint16_t start_sec, uint16_t size_sec, void (*putchar_fn)(char)) {
    uint8_t sec_buf[512];
    for (uint16_t s = 0; s < size_sec; s++) {
        disk_read_sector(boot_drive, start_sec + s, sec_buf);
        for (int i = 0; i < 512; i++) {
            char c = (char)sec_buf[i];
            if (c == 0)
                return 0;
            if (c == '\r')
                continue;
            if (c == '\n') {
                putchar_fn('\r');
                putchar_fn('\n');
                continue;
            }
            if (c >= 0x20 && c < 0x7F)
                putchar_fn(c);
        }
    }
    return 0;
}

int fs_alloc_file(const char *name_11, uint16_t size_sec, uint16_t *out_start) {
    uint16_t next = get_next_free();
    int slot = -1;
    for (int i = 16; i < 512; i += ENTRY_SIZE) {
        if (root_buf[i] == 0) {
            slot = i;
            break;
        }
    }
    if (slot < 0)
        return -1;
    dir_entry_t *e = (dir_entry_t *)&root_buf[slot];
    memcpy(e->name, name_11, NAME_SIZE);
    e->start_sec = next;
    e->size_sec = size_sec;
    e->reserved = 0;
    set_next_free(next + size_sec);
    *out_start = next;
    root_dirty = 1;
    return 0;
}

void fs_write_root(void) {
    if (!root_dirty)
        return;
    memcpy(ROOT_CACHE, root_buf, 512);
    root_dirty = 0;
}

int fs_remove(const char *name_11) {
    for (int i = 16; i < 512; i += ENTRY_SIZE) {
        dir_entry_t *e = (dir_entry_t *)&root_buf[i];
        if (e->name[0] == 0)
            continue;
        if (name_match(e->name, name_11)) {
            memset(e, 0, ENTRY_SIZE);
            root_dirty = 1;
            return 0;
        }
    }
    return -1;
}

void fs_format(void) {
    memset(root_buf, 0, 512);
    root_buf[0] = 0x01;
    set_next_free(FS_DATA_START);
    root_dirty = 1;
}
