#ifndef DISK_H
#define DISK_H

#include <stdint.h>

/* Read one sector (512 bytes) from LBA into buf. Drive 0 = boot drive. Returns 0 on success. */
int disk_read_sector(uint8_t drive, uint32_t lba, void *buf);

#endif
