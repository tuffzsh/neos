#!/usr/bin/env python3
"""
Inject a .PKG file into a NeOS disk image so it appears as a file (e.g. CORE.PKG).
The package can then be installed in NeOS with: pkg install core

Disk layout: sector 16 = root (entry 0 = superblock with next_free at bytes 11-12, entries 1-31 = files).
"""
import sys
import os

SECTOR = 512
ROOT_SECTOR = 16
ENTRY_SIZE = 16
SUPERBLOCK_NEXT_FREE = 11
FIRST_ENTRY_OFF = 16

def lba_to_chs(lba):
    """1.44MB: 18 sectors/track, 2 heads. Return (cyl, head, sect_1based)."""
    sect = (lba % 18) + 1
    head = (lba // 18) % 2
    cyl = lba // 36
    return (cyl, head, sect)

def main():
    if len(sys.argv) != 3:
        print("Usage: python inject_pkg.py <neos.img> <package.pkg>", file=sys.stderr)
        sys.exit(1)
    img_path = sys.argv[1]
    pkg_path = sys.argv[2]
    if not os.path.isfile(img_path):
        print(f"Image not found: {img_path}", file=sys.stderr)
        sys.exit(1)
    if not os.path.isfile(pkg_path):
        print(f"Package not found: {pkg_path}", file=sys.stderr)
        sys.exit(1)

    with open(pkg_path, "rb") as f:
        pkg_data = f.read()
    pkg_sectors = (len(pkg_data) + SECTOR - 1) // SECTOR

    with open(img_path, "r+b") as f:
        # Read sector 16 (root)
        f.seek(ROOT_SECTOR * SECTOR)
        root = bytearray(f.read(SECTOR))

        next_free = int.from_bytes(root[SUPERBLOCK_NEXT_FREE:SUPERBLOCK_NEXT_FREE + 2], "little")
        if root[0] != 0x01 or next_free < 17:
            root[0] = 0x01
            next_free = 17
            root[SUPERBLOCK_NEXT_FREE:SUPERBLOCK_NEXT_FREE + 2] = (17).to_bytes(2, "little")
        # Find free dir entry (entries 1..31, offset 16..511)
        slot_off = None
        for off in range(FIRST_ENTRY_OFF, SECTOR, ENTRY_SIZE):
            if root[off] == 0:
                slot_off = off
                break
        if slot_off is None:
            print("No free directory entry in image.", file=sys.stderr)
            sys.exit(1)

        # Name from pkg filename: "core.pkg" -> "CORE     PKG"
        base = os.path.splitext(os.path.basename(pkg_path))[0].upper()[:8].ljust(8)
        ext = "PKG"
        name83 = (base + ext).encode("ascii")
        root[slot_off:slot_off + 11] = name83
        root[slot_off + 11:slot_off + 13] = next_free.to_bytes(2, "little")
        root[slot_off + 13:slot_off + 15] = pkg_sectors.to_bytes(2, "little")
        root[slot_off + 15] = 0

        new_next_free = next_free + pkg_sectors
        root[SUPERBLOCK_NEXT_FREE:SUPERBLOCK_NEXT_FREE + 2] = new_next_free.to_bytes(2, "little")

        # Write root back
        f.seek(ROOT_SECTOR * SECTOR)
        f.write(root)

        # Write pkg data at next_free (LBA)
        f.seek(next_free * SECTOR)
        if len(pkg_data) % SECTOR:
            pkg_data = pkg_data + b"\0" * (SECTOR - len(pkg_data) % SECTOR)
        f.write(pkg_data)

    print(f"Injected {pkg_path} at sector {next_free} ({pkg_sectors} sectors). Use: pkg install {base.strip().lower()}")

if __name__ == "__main__":
    main()
