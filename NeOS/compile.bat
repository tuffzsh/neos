@echo off
setlocal EnableDelayedExpansion
title NeOS Build
echo ============================================
echo   NeOS - Simple OS Build Script
echo ============================================
echo.

set "SRC=src"
set "BUILD=build"
set "BOOT=%SRC%\boot"
set "KERNEL=%SRC%\kernel"
set "OUT_IMG=%BUILD%\neos.img"
set "OUT_ISO=%BUILD%\neos.iso"

:: Check for FASM
where fasm >nul 2>&1
if errorlevel 1 (
    echo [ERROR] FASM not found in PATH.
    echo Install Flat Assembler and add it to PATH, or place fasm.exe in tools\
    if exist "tools\fasm.exe" (
        set "FASM=tools\fasm.exe"
    ) else (
        echo Get FASM from: https://flatassembler.net/
        exit /b 1
    )
) else (
    set "FASM=fasm"
)

if not exist "%BUILD%" mkdir "%BUILD%"

:: Assemble boot sector
echo [1/4] Assembling boot sector...
"%FASM%" "%BOOT%\boot.asm" "%BUILD%\boot.bin"
if errorlevel 1 ( echo Boot assembly failed. & exit /b 1 )

:: Assemble kernel
echo [2/4] Assembling kernel...
"%FASM%" "%KERNEL%\kernel.asm" "%BUILD%\kernel.bin"
if errorlevel 1 ( echo Kernel assembly failed. & exit /b 1 )

:: Build floppy image (1.44 MB = 1474560 bytes)
:: Layout: sector 0 = boot (512 bytes), sectors 1+ = kernel
echo [3/4] Building disk image...
powershell -NoProfile -Command ^
  "$b = [System.IO.File]::ReadAllBytes('%BUILD%\boot.bin'); " ^
  "$k = [System.IO.File]::ReadAllBytes('%BUILD%\kernel.bin'); " ^
  "$size = 1474560; " ^
  "$img = New-Object byte[] $size; " ^
  "[Array]::Copy($b, 0, $img, 0, $b.Length); " ^
  "[Array]::Copy($k, 0, $img, 512, [Math]::Min($k.Length, $size - 512)); " ^
  "[System.IO.File]::WriteAllBytes('%OUT_IMG%', $img)"
if errorlevel 1 ( echo Image creation failed. & exit /b 1 )
echo   Created %OUT_IMG%

:: Create ISO (El Torito bootable) if mkisofs is available
echo [4/4] Creating ISO...
where mkisofs >nul 2>&1
if errorlevel 1 (
    if exist "tools\mkisofs.exe" ( set "MKISO=tools\mkisofs.exe" ) else ( set "MKISO=" )
) else (
    set "MKISO=mkisofs"
)
if defined MKISO (
    "%MKISO%" -o "%OUT_ISO%" -b neos.img -c boot.cat -no-emul-boot -boot-load-size 2880 -boot-info-table -V NeOS "%BUILD%" 2>nul
    if exist "%OUT_ISO%" (
        echo   Created %OUT_ISO%
    ) else (
        :: Try with -eltorito-boot
        "%MKISO%" -o "%OUT_ISO%" -eltorito-boot neos.img -no-emul-boot -V NeOS "%BUILD%" 2>nul
        if exist "%OUT_ISO%" ( echo   Created %OUT_ISO% ) else ( echo   ISO creation failed - mkisofs syntax may differ. )
    )
) else (
    echo   mkisofs not found. Skipping ISO.
    echo   To build ISO: install cdrtools ^(mkisofs^) and add to PATH, or place in tools\
    echo   You can still boot from: %OUT_IMG%
    echo   e.g. Rufus, or QEMU: qemu-system-i386 -fda %OUT_IMG%
)

echo.
echo ============================================
echo   Build complete.
echo   Bootable image: %OUT_IMG%
if exist "%OUT_ISO%" echo   Bootable ISO:    %OUT_ISO%
echo ============================================
endlocal
