#include "disk.h"
#include "port.h"
#include <stddef.h>

#define FDC_DOR  0x3F2
#define FDC_MSR  0x3F4
#define FDC_FIFO 0x3F5
#define FDC_CCR  0x3F7

static void fdc_motor_on(uint8_t drive) {
    outb(FDC_DOR, 0x1C | (drive & 3));
    for (volatile int i = 0; i < 300000; i++)
        ;
}

static void fdc_motor_off(uint8_t drive) {
    (void)drive;
    outb(FDC_DOR, 0x0C);
}

static uint8_t fdc_read_status(void) {
    return inb(FDC_MSR);
}

static void fdc_send_cmd(uint8_t cmd) {
    for (int i = 0; i < 10; i++) {
        if (fdc_read_status() & 0x80) {
            outb(FDC_FIFO, cmd);
            return;
        }
        io_wait();
    }
}

static uint8_t fdc_read_data(void) {
    for (int i = 0; i < 10; i++) {
        if (fdc_read_status() & 0x40) {
            return inb(FDC_FIFO);
        }
        io_wait();
    }
    return 0xFF;
}

/* LBA to CHS: 18 sectors/track, 2 heads */
static void lba_to_chs(uint32_t lba, uint8_t *cyl, uint8_t *head, uint8_t *sec) {
    *sec = (lba % 18) + 1;
    *head = (lba / 18) % 2;
    *cyl = (uint8_t)(lba / 36);
}

int disk_read_sector(uint8_t drive, uint32_t lba, void *buf) {
    uint8_t cyl, head, sec;
    lba_to_chs(lba, &cyl, &head, &sec);

    fdc_motor_on(drive);

    outb(FDC_CCR, 0);
    fdc_send_cmd(0x0F);
    fdc_read_data();

    fdc_send_cmd(0x07);
    fdc_send_cmd(0);
    fdc_send_cmd(cyl);

    fdc_send_cmd(0x0F);
    fdc_read_data();

    fdc_send_cmd(0x46);
    fdc_send_cmd((head << 2) | (drive & 3));
    fdc_send_cmd(cyl);
    fdc_send_cmd(head);
    fdc_send_cmd(sec);
    fdc_send_cmd(2);
    fdc_send_cmd(18);
    fdc_send_cmd(0x1B);
    fdc_send_cmd(0xFF);

    for (int i = 0; i < 7; i++)
        fdc_read_data();

    uint16_t *p = (uint16_t *)buf;
    for (int i = 0; i < 256; i++) {
        uint16_t w = (uint16_t)fdc_read_data();
        w |= (uint16_t)fdc_read_data() << 8;
        p[i] = w;
    }

    for (int i = 0; i < 7; i++)
        fdc_read_data();

    fdc_motor_off(drive);
    return 0;
}
