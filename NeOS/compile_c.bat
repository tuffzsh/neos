@echo off
setlocal EnableDelayedExpansion
title NeOS Build (C kernel)
echo ============================================
echo   NeOS - C Kernel Build (32-bit PM)
echo ============================================
echo.

set "SRC=src"
set "BUILD=build"
set "BOOT=%SRC%\boot"
set "KERNEL=%SRC%\kernel"
set "OUT_IMG=%BUILD%\neos.img"
set "OUT_ISO=%BUILD%\neos.iso"

:: Use toolchain in project if present; else PATH
set "GCC_PREFIX="
if exist "tools\i686-elf\bin\i686-elf-gcc.exe" (
    set "GCC_PREFIX=tools\i686-elf\bin\"
) else (
    where i686-elf-gcc >nul 2>&1
    if errorlevel 1 (
        echo [ERROR] i686-elf-gcc not found.
        echo.
        echo Run the one-time setup to download the C compiler into this project:
        echo   setup_c_build.bat
        echo.
        echo Or install from github.com/lordmilko/i686-elf-tools/releases
        echo and add the bin folder to PATH.
        exit /b 1
    )
)

:: Check for FASM (boot sector)
where fasm >nul 2>&1
if errorlevel 1 (
    if exist "tools\fasm.exe" ( set "FASM=tools\fasm.exe" ) else ( set "FASM=" )
) else (
    set "FASM=fasm"
)
if not defined FASM (
    echo [ERROR] FASM not found. Add fasm to PATH or tools\
    exit /b 1
)

if not exist "%BUILD%" mkdir "%BUILD%"

:: Build boot sector (PM boot)
echo [1/5] Assembling boot (PM)...
"%FASM%" "%BOOT%\boot_pm.asm" "%BUILD%\boot.bin"
if errorlevel 1 ( echo Boot assembly failed. & exit /b 1 )

:: Build C kernel: compile from src/kernel with include path
echo [2/5] Compiling C kernel...
set "INC=%CD%\src\kernel"
"%GCC_PREFIX%i686-elf-gcc" -ffreestanding -O2 -Wall -Wextra -fno-stack-protector -I"%INC%" -c -o "%BUILD%\kernel.o" "%KERNEL%\kernel.c"
if errorlevel 1 ( echo kernel.c failed. & exit /b 1 )
"%GCC_PREFIX%i686-elf-gcc" -ffreestanding -O2 -I"%INC%" -c -o "%BUILD%\vga.o" "%KERNEL%\vga.c"
if errorlevel 1 ( echo vga.c failed. & exit /b 1 )
"%GCC_PREFIX%i686-elf-gcc" -ffreestanding -O2 -I"%INC%" -c -o "%BUILD%\keyboard.o" "%KERNEL%\keyboard.c"
if errorlevel 1 ( echo keyboard.c failed. & exit /b 1 )
"%GCC_PREFIX%i686-elf-gcc" -ffreestanding -O2 -I"%INC%" -c -o "%BUILD%\disk.o" "%KERNEL%\disk.c"
if errorlevel 1 ( echo disk.c failed. & exit /b 1 )
"%GCC_PREFIX%i686-elf-gcc" -ffreestanding -O2 -I"%INC%" -c -o "%BUILD%\fs.o" "%KERNEL%\fs.c"
if errorlevel 1 ( echo fs.c failed. & exit /b 1 )
"%GCC_PREFIX%i686-elf-gcc" -ffreestanding -O2 -I"%INC%" -c -o "%BUILD%\mem.o" "%KERNEL%\mem.c"
if errorlevel 1 ( echo mem.c failed. & exit /b 1 )
"%GCC_PREFIX%i686-elf-gcc" -ffreestanding -O2 -I"%INC%" -c -o "%BUILD%\entry.o" "%KERNEL%\entry.S"
if errorlevel 1 ( echo entry.S failed. & exit /b 1 )

echo [3/5] Linking kernel...
"%GCC_PREFIX%i686-elf-ld" -T "%KERNEL%\link.ld" -nostdlib -lgcc -o "%BUILD%\kernel.elf" "%BUILD%\entry.o" "%BUILD%\kernel.o" "%BUILD%\vga.o" "%BUILD%\keyboard.o" "%BUILD%\disk.o" "%BUILD%\fs.o" "%BUILD%\mem.o"
if errorlevel 1 ( echo Link failed. & exit /b 1 )
"%GCC_PREFIX%i686-elf-objcopy" -O binary "%BUILD%\kernel.elf" "%BUILD%\kernel.bin"
if errorlevel 1 ( echo objcopy failed. & exit /b 1 )

:: Build disk image
echo [4/5] Building disk image...
powershell -NoProfile -Command ^
  "$b = [System.IO.File]::ReadAllBytes('%BUILD%\boot.bin'); " ^
  "$k = [System.IO.File]::ReadAllBytes('%BUILD%\kernel.bin'); " ^
  "$size = 1474560; " ^
  "$img = New-Object byte[] $size; " ^
  "[Array]::Copy($b, 0, $img, 0, $b.Length); " ^
  "[Array]::Copy($k, 0, $img, 512, [Math]::Min($k.Length, $size - 512)); " ^
  "[System.IO.File]::WriteAllBytes('%OUT_IMG%', $img)"
if errorlevel 1 ( echo Image failed. & exit /b 1 )
echo   Created %OUT_IMG%

:: ISO (optional)
echo [5/5] Creating ISO...
where mkisofs >nul 2>&1
if errorlevel 1 ( set "MKISO=" ) else ( set "MKISO=mkisofs" )
if not defined MKISO ( if exist "tools\mkisofs.exe" set "MKISO=tools\mkisofs.exe" )
if defined MKISO (
    "%MKISO%" -o "%OUT_ISO%" -b neos.img -c boot.cat -no-emul-boot -boot-load-size 2880 -boot-info-table -V NeOS "%BUILD%" 2>nul
    if exist "%OUT_ISO%" ( echo   Created %OUT_ISO% )
)

echo.
echo ============================================
echo   Build complete. C kernel: %OUT_IMG%
echo ============================================
endlocal
