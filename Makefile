# Makefile for Cross-Platform Assembly Web Server
# Supports both Linux and Windows builds

# Detect OS
ifeq ($(OS),Windows_NT)
    DETECTED_OS := Windows
else
    DETECTED_OS := $(shell uname -s)
endif

# Linux build configuration
NASM_LINUX = nasm
LD_LINUX = ld
NASM_FLAGS_LINUX = -f elf64 -D LINUX
LD_FLAGS_LINUX = 
OUTPUT_LINUX = server

# Windows build configuration
NASM_WINDOWS = nasm
# For Windows, we'll use GoLink (lightweight) or MSVC link.exe
# You'll need to have GoLink or MSVC build tools installed
LD_WINDOWS = golink
NASM_FLAGS_WINDOWS = -f win64 -D WINDOWS
LD_FLAGS_WINDOWS = /entry:_start kernel32.dll ws2_32.dll
OUTPUT_WINDOWS = server.exe

# Source file
SRC = server.asm

.PHONY: all clean linux windows test-linux test-windows help

# Default target based on detected OS
all:
ifeq ($(DETECTED_OS),Windows)
	@echo "Detected Windows - building Windows version"
	@$(MAKE) windows
else
	@echo "Detected Linux - building Linux version"
	@$(MAKE) linux
endif

# Linux build
linux: $(OUTPUT_LINUX)

$(OUTPUT_LINUX): $(SRC)
	$(NASM_LINUX) $(NASM_FLAGS_LINUX) $(SRC) -o server.o
	$(LD_LINUX) $(LD_FLAGS_LINUX) server.o -o $(OUTPUT_LINUX)
	@echo "Linux build complete: $(OUTPUT_LINUX)"

# Windows build
windows: $(OUTPUT_WINDOWS)

$(OUTPUT_WINDOWS): $(SRC)
	$(NASM_WINDOWS) $(NASM_FLAGS_WINDOWS) $(SRC) -o server.obj
	$(LD_WINDOWS) $(LD_FLAGS_WINDOWS) /fo $(OUTPUT_WINDOWS) server.obj
	@echo "Windows build complete: $(OUTPUT_WINDOWS)"

# Alternative Windows build using MSVC linker
windows-msvc: $(SRC)
	$(NASM_WINDOWS) $(NASM_FLAGS_WINDOWS) $(SRC) -o server.obj
	link /SUBSYSTEM:CONSOLE /ENTRY:_start server.obj kernel32.lib ws2_32.lib
	@echo "Windows build complete (MSVC): server.exe"

# Clean build artifacts
clean:
ifeq ($(DETECTED_OS),Windows)
	@if exist server.obj del server.obj
	@if exist $(OUTPUT_WINDOWS) del $(OUTPUT_WINDOWS)
	@echo "Cleaned Windows build artifacts"
else
	rm -f server.o $(OUTPUT_LINUX)
	@echo "Cleaned Linux build artifacts"
endif

# Run Linux server
run-linux: linux
	./$(OUTPUT_LINUX)

# Run Windows server
run-windows: windows
	./$(OUTPUT_WINDOWS)

# Test endpoints (Linux)
test-linux:
	@echo "Testing root endpoint..."
	@curl -s http://localhost:8080/ || echo "Server not running?"
	@echo ""
	@echo "Testing /api/status..."
	@curl -s http://localhost:8080/api/status || echo "Server not running?"
	@echo ""
	@echo "Testing /api/time..."
	@curl -s http://localhost:8080/api/time || echo "Server not running?"
	@echo ""
	@echo "Testing 404..."
	@curl -s http://localhost:8080/notfound || echo "Server not running?"
	@echo ""

# Test endpoints (Windows - using PowerShell)
test-windows:
	@powershell -Command "Write-Host 'Testing root endpoint...'; try { (Invoke-WebRequest -Uri http://localhost:8080/).Content } catch { Write-Host 'Server not running?' }"
	@powershell -Command "Write-Host 'Testing /api/status...'; try { (Invoke-WebRequest -Uri http://localhost:8080/api/status).Content } catch { Write-Host 'Server not running?' }"
	@powershell -Command "Write-Host 'Testing /api/time...'; try { (Invoke-WebRequest -Uri http://localhost:8080/api/time).Content } catch { Write-Host 'Server not running?' }"
	@powershell -Command "Write-Host 'Testing 404...'; try { (Invoke-WebRequest -Uri http://localhost:8080/notfound).Content } catch { $$_.Exception.Message }"

# Help
help:
	@echo "Assembly Web Server - Build System"
	@echo ""
	@echo "Targets:"
	@echo "  all              - Build for detected OS (default)"
	@echo "  linux            - Build Linux version"
	@echo "  windows          - Build Windows version (requires GoLink)"
	@echo "  windows-msvc     - Build Windows version (requires MSVC)"
	@echo "  clean            - Remove build artifacts"
	@echo "  run-linux        - Build and run Linux server"
	@echo "  run-windows      - Build and run Windows server"
	@echo "  test-linux       - Test all endpoints (requires curl)"
	@echo "  test-windows     - Test all endpoints (PowerShell)"
	@echo "  help             - Show this help message"
	@echo ""
	@echo "Examples:"
	@echo "  make linux       - Build for Linux"
	@echo "  make windows     - Build for Windows"
	@echo "  make run-linux   - Run Linux server on port 8080"
