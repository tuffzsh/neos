#!/usr/bin/env python3
"""
Create a NeOS .PKG package file.

Format: first sector (512 bytes):
  byte 0: N = number of files (1-33)
  then N entries of 15 bytes: 11 (8.3 name, space-padded) + 2 (start sector, LE) + 2 (size sectors, LE)
Then file data, each file padded to 512-byte sectors.

Usage: python mkpkg.py <pkgname> <file1> [file2 ...]
  Output: <pkgname>.pkg (e.g. python mkpkg.py core readme.txt -> core.pkg)
"""
import sys
import os

SECTOR = 512
MAX_FILES = 33
ENTRY_SIZE = 15  # 11 name + 2 start + 2 size

def to_83(name):
    """Convert to 8.3 uppercase, space-padded."""
    base, _, ext = name.partition(".")
    base = (base or "FILE")[:8].upper().ljust(8)
    ext = ext[:3].upper().ljust(3)
    return (base + ext).encode("ascii")

def main():
    if len(sys.argv) < 3:
        print("Usage: python mkpkg.py <pkgname> <file1> [file2 ...]", file=sys.stderr)
        sys.exit(1)
    pkgname = sys.argv[1].strip().lower()
    files = sys.argv[2:]
    if len(files) > MAX_FILES:
        print(f"At most {MAX_FILES} files per package.", file=sys.stderr)
        sys.exit(1)

    # Build list of (83_name, content)
    entries = []
    for path in files:
        if not os.path.isfile(path):
            print(f"Not a file: {path}", file=sys.stderr)
            sys.exit(1)
        name83 = to_83(os.path.basename(path))
        with open(path, "rb") as f:
            data = f.read()
        entries.append((name83, data))

    # Header sector
    header = bytearray(SECTOR)
    header[0] = len(entries)
    data_offset = 0
    for i, (name83, data) in enumerate(entries):
        off = 1 + i * ENTRY_SIZE
        header[off:off + 11] = name83
        size_sectors = (len(data) + SECTOR - 1) // SECTOR
        header[off + 11:off + 13] = data_offset.to_bytes(2, "little")
        header[off + 13:off + 15] = size_sectors.to_bytes(2, "little")
        data_offset += size_sectors

    # File data (each padded to sector)
    body = bytearray()
    for _, data in entries:
        body.extend(data)
        remainder = len(data) % SECTOR
        if remainder:
            body.extend(b"\0" * (SECTOR - remainder))

    out_path = pkgname + ".pkg"
    with open(out_path, "wb") as f:
        f.write(header)
        f.write(body)
    print(f"Created {out_path} ({1 + (len(body) // SECTOR)} sectors)")

if __name__ == "__main__":
    main()
