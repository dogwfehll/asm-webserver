@echo off
REM Build script for Windows - builds Linux version using WSL

echo Building Assembly Web Server for Linux (via WSL)...

REM Check if WSL is available
wsl --status >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    echo Error: WSL not found. Please install WSL or build directly on Linux.
    echo Visit: https://docs.microsoft.com/en-us/windows/wsl/install
    exit /b 1
)

REM Check if NASM is installed in WSL
wsl bash -c "which nasm" >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    echo Error: NASM not installed in WSL.
    echo Install with: wsl sudo apt update ^&^& wsl sudo apt install nasm
    exit /b 1
)

REM Build using WSL
echo Compiling with NASM...
wsl bash -c "nasm -f elf64 -D LINUX server.asm -o server.o"
if %ERRORLEVEL% NEQ 0 (
    echo Error: Compilation failed
    exit /b 1
)

echo Linking...
wsl bash -c "ld server.o -o server"
if %ERRORLEVEL% NEQ 0 (
    echo Error: Linking failed
    exit /b 1
)

echo Cleaning up...
wsl bash -c "rm server.o"

echo.
echo Build successful!
echo Run with: wsl ./server
echo Server will listen on port 8080
