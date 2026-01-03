# Quick Start Guide

## For Linux Users

### Build and Run:
```bash
# Make the build script executable
chmod +x build-linux.sh

# Build
./build-linux.sh

# Run the server
./server
```

The server will start on port 8080.

### Test:
```bash
# In another terminal
curl http://localhost:8080/
curl http://localhost:8080/api/status
curl http://localhost:8080/api/time
```

## For Windows Users (Deploying to Linux)

### Option 1: Using WSL (Windows Subsystem for Linux)

If you have WSL installed:
```powershell
# Run the build script
.\build-linux.bat

# Run the server in WSL
wsl ./server
```

### Option 2: Manual Build with NASM on Windows

If you have NASM installed on Windows:
```powershell
# Compile (creates object file only - needs Linux to link)
nasm -f elf64 -D LINUX server.asm -o server.o
```

Then transfer `server.o` to your Linux server and link it there:
```bash
# On Linux
ld server.o -o server
./server
```

### Option 3: Build Directly on Linux Server

Simply transfer these files to your Linux server:
- `server.asm`
- `build-linux.sh`

Then run the build script on Linux.

## Testing the Server

Once the server is running, you can test it with:

### Using curl (Linux/Mac/WSL):
```bash
curl http://localhost:8080/
curl http://localhost:8080/api/status
curl http://localhost:8080/api/time
curl http://localhost:8080/invalid  # Test 404
```

### Using PowerShell (Windows):
```powershell
Invoke-WebRequest -Uri http://localhost:8080/ | Select-Object -ExpandProperty Content
Invoke-WebRequest -Uri http://localhost:8080/api/status | Select-Object -ExpandProperty Content
Invoke-WebRequest -Uri http://localhost:8080/api/time | Select-Object -ExpandProperty Content
```

### Using a Web Browser:
Open these URLs:
- http://localhost:8080/
- http://localhost:8080/api/status
- http://localhost:8080/api/time

## Troubleshooting

### "Permission denied" when running ./server
```bash
chmod +x server
```

### "Address already in use"
Something is already running on port 8080. Either stop it, or edit `server.asm` and change the PORT constant (line 50).

### NASM not found
**On Linux:**
```bash
sudo apt install nasm  # Debian/Ubuntu
sudo yum install nasm  # RedHat/CentOS
```

**On Windows:**
Download from: https://www.nasm.us/

## Architecture Notes

- **Platform**: x86-64 only
- **OS**: Linux (ELF64 format)
- **Protocol**: HTTP/1.1
- **Methods**: GET only
- **Port**: 8080 (configurable)
- **Dependencies**: None (uses direct syscalls)

## API Reference

### GET /
Returns HTML welcome page with endpoint links.

**Response:**
```
Content-Type: text/html
Status: 200 OK
```

### GET /api/status
Returns server status in JSON.

**Response:**
```json
{
  "status": "ok",
  "server": "asm-server",
  "version": "1.0"
}
```

### GET /api/time
Returns current Unix timestamp.

**Response:**
```json
{
  "timestamp": 1735876800
}
```

### Any other path
Returns 404 error.

**Response:**
```json
{
  "error": "Not Found"
}
```

## Performance

This is a single-threaded blocking server for educational purposes. Each request is processed sequentially. For production use, you would want to add:
- Multi-threading or multi-processing
- Connection pooling
- Request timeouts
- Error handling
- Additional HTTP methods and headers
