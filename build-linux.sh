#!/bin/bash
# Build script for Linux

echo "Building Assembly Web Server for Linux..."

# Compile
nasm -f elf64 -D LINUX server.asm -o server.o

if [ $? -ne 0 ]; then
    echo "Error: NASM compilation failed"
    exit 1
fi

# Link
ld server.o -o server

if [ $? -ne 0 ]; then
    echo "Error: Linking failed"
    exit 1
fi

echo "Build successful! Executable: ./server"
echo "Run with: ./server"
echo "Server will listen on port 8080"

# Clean up object file
rm server.o
