@echo off
title NeOS - C toolchain setup
echo.
echo This will download the i686-elf C compiler into this project
echo so you don't have to install anything system-wide.
echo.
echo One-time download, about 290 MB.
echo.
pause

powershell -ExecutionPolicy Bypass -File "%~dp0tools\setup_c_toolchain.ps1"
if errorlevel 1 (
    echo.
    echo If the script failed, do this manually:
    echo 1. Open https://github.com/lordmilko/i686-elf-tools/releases/tag/7.1.0
    echo 2. Download "i686-elf-tools-windows.zip"
    echo 3. Extract it so that: NeOS\tools\i686-elf\bin\i686-elf-gcc.exe exists
    echo    (e.g. if the zip contains folder "i686-elf-tools-7.1.0", put that folder
    echo     inside NeOS\tools\ and rename it to "i686-elf")
    echo.
)
pause
