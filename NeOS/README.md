# NeOS

A minimal operating system for x86 with two kernels:

- **ASM kernel** (real mode) – Full FASM: boot + kernel, shell, FS, package manager. Build with `compile.bat`.
- **C kernel** (32-bit protected mode) – Boot in FASM, kernel in C: VGA, keyboard, shell, FS (list/cat). Build with `compile_c.bat`. Use this as the base for a richer UI and better tooling.

## Requirements

- **Windows** (e.g. Windows 11)
- **FASM** – [flatassembler.net](https://flatassembler.net/) – add `fasm.exe` to PATH or put it in `tools\`
- **mkisofs** (optional) – for bootable ISO (cdrtools or MSYS2)

For the **C kernel** you need the i686-elf compiler **once** (no system-wide install):

- **One-time setup:** Double‑click **`setup_c_build.bat`**. It downloads the compiler (~290 MB) into `tools\i686-elf\`. After that, **`compile_c.bat`** works with no other installs.
- Or install [lordmilko/i686-elf-tools](https://github.com/lordmilko/i686-elf-tools/releases) yourself and add its `bin` folder to PATH.

## Project layout

```
NeOS/
  compile.bat       - Build ASM kernel (real mode) → neos.img
  compile_c.bat     - Build C kernel (32-bit PM) → neos.img
  src/
    boot/
      boot.asm      - Boot (real mode, loads ASM kernel)
      boot_pm.asm   - Boot (loads kernel to 0x10000, switches to PM)
    kernel/
      kernel.asm    - ASM kernel (shell, FS, pkg)
      entry.S       - 32-bit kernel entry (PM)
      kernel.c      - C kernel (main, shell)
      vga.c, keyboard.c, disk.c, fs.c, mem.c
  build/
    neos.img
```

## Build

**ASM kernel (full features, real mode):**

```bat
compile.bat
```

**C kernel (32-bit, for extending with UI and more C code):**

1. One-time: run **`setup_c_build.bat`** to download the C toolchain into the project.
2. Then run **`compile_c.bat`**.

Both produce **build\neos.img**. The C build uses `boot_pm.asm` and the compiler in `tools\i686-elf\bin\` (or in PATH).

## Booting

- **QEMU (image):**  
  `qemu-system-i386 -fda build\neos.img`

- **QEMU (ISO):**  
  `qemu-system-i386 -cdrom build\neos.iso`

- **Real hardware:**  
  Use [Rufus](https://rufus.ie/) or similar to write **neos.img** to a USB drive (floppy image mode), or burn **neos.iso** to a CD.

## Commands

| Command   | Description              |
|----------|--------------------------|
| `help`   | List commands            |
| `clear`  | Clear the screen         |
| `echo ...` | Print the rest of the line |
| `reboot` | Reboot (INT 19h)         |
| `ls`     | List files (after install) |
| `install`| Guided install (format FS, create system files) |
| `pkg install <name>` | Install package `name.PKG` from disk |
| `pkg list` | List installed files (same as ls) |
| `pkg remove <file>` | Remove a file from the filesystem |
| `cat <file>` | Show file contents |

## Package manager

NeOS has a **real** package manager (no network). Packages are `.PKG` files on the same disk.

- **pkg install &lt;name&gt;** – Finds `NAME.PKG` in the root directory, reads its manifest, allocates sectors, and extracts each file into the filesystem.
- **pkg list** – Lists installed files (same as `ls`).
- **pkg remove &lt;file&gt;** – Removes a file (clears its directory entry; sectors are not reclaimed).

### Creating and adding packages (on Windows)

1. **Create a .PKG file** (bundle of files into one package):

   ```bat
   python tools\mkpkg.py <pkgname> <file1> [file2 ...]
   ```
   Example: `python tools\mkpkg.py core readme.txt welcome.txt` → creates `core.pkg`.

2. **Inject the package into the disk image** so NeOS can see it:

   ```bat
   python tools\inject_pkg.py build\neos.img core.pkg
   ```
   You can inject into a fresh image (the script will init the superblock) or into one that already had **install** run (it will append at `next_free`). Boot NeOS, run **pkg install core** to extract the package files.

Package format: first sector = N (number of files) + N×15 bytes (11-char name + start sector + size in sectors); then raw file data, sector-aligned.

## Filesystem

- **Sector 0:** Boot sector  
- **Sectors 1–15:** Kernel  
- **Sector 16:** Root directory: entry 0 = superblock (byte 0=0x01, bytes 11–12 = next free data sector); entries 1–31 = files (16 bytes: 11-char name + start sector + size in sectors)  
- **Sector 17+:** File data  

Run **install** and choose to format and create system files; then **ls** will show `README  TXT` and `WELCOME TXT`.

## C kernel notes

- **Boot:** `boot_pm.asm` loads the kernel to 0x10000 and the root sector (16) to 0x90000, then switches to 32-bit protected mode and jumps to the kernel.
- **Kernel:** C code runs at 0x10000 with a flat GDT. It uses VGA at 0xB8000, PS/2 keyboard (ports 0x60/0x64), and a floppy driver for reading file data. Root directory is taken from the copy at 0x90000.
- **Commands (C build):** `help`, `clear`, `echo`, `ls`, `cat <file>`, `reboot`. More commands and the full pkg manager can be added in C on top of `fs.c` and `disk.c`.
- **Adding a UI:** You can add a simple text UI (menus, forms) or, later, a minimal graphics mode (e.g. VBE or VGA mode 13h) and draw in C.

## License

Use and modify as you like.
