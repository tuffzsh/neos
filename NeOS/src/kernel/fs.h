#ifndef FS_H
#define FS_H

#include <stdint.h>

#define FS_ROOT_SECTOR  16
#define FS_DATA_START   17
#define ENTRY_SIZE      16
#define NAME_SIZE       11

typedef struct {
    char name[NAME_SIZE];
    uint16_t start_sec;
    uint16_t size_sec;
    uint8_t reserved;
} __attribute__((packed)) dir_entry_t;

/* Root sector is also cached at 0x90000 by boot. */
#define ROOT_CACHE ((uint8_t *)0x90000)

void fs_init(uint8_t boot_drive);
void fs_list(void);
int fs_find(const char *name_11, uint16_t *start_sec, uint16_t *size_sec);
int fs_read_file(uint16_t start_sec, uint16_t size_sec, void (*putchar_fn)(char));
int fs_alloc_file(const char *name_11, uint16_t size_sec, uint16_t *out_start);
void fs_write_root(void);
int fs_remove(const char *name_11);
void fs_format(void);

#endif
