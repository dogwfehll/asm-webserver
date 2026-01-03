# Assembly Web Server - Production Ready

A production-grade HTTP web server written entirely in x86-64 assembly language with Docker deployment support.

## ✨ Features

- ✅ **Pure Assembly** - No dependencies, direct system calls
- ✅ **Cross-platform** - Windows & Linux support
- ✅ **Docker Ready** - Full container support with health checks
- ✅ **Production Logging** - Error and access logs with rotation support
- ✅ **Health Monitoring** - `/health` endpoint for load balancers
- ✅ **HTTP/1.1 Protocol** - Proper header handling
- ✅ **RESTful API** - JSON and HTML responses
- ✅ **Resource Efficient** - Minimal memory footprint (~7KB binary)
- ✅ **Security Hardened** - Non-root execution, read-only filesystem

## Prerequisites

### For Linux:
- NASM assembler (`sudo apt install nasm` or `sudo yum install nasm`)
- GNU ld linker (usually pre-installed)
- Optional: `curl` for testing

### For Windows:
- NASM assembler ([download here](https://www.nasm.us/))
- One of the following linkers:
  - **GoLink** (recommended, lightweight) - [download here](http://www.godevtool.com/)
  - **MSVC Build Tools** (includes link.exe)
- Optional: PowerShell (pre-installed on Windows)

### For Docker (Recommended for Production):
- Docker ([install guide](https://docs.docker.com/get-docker/))
- Docker Compose ([install guide](https://docs.docker.com/compose/install/))

## 🚀 Quick Start with Docker

The fastest way to run the server:

```bash
# Deploy with one command
chmod +x deploy-docker.sh
./deploy-docker.sh
```

Server is now running at http://localhost:8080

**Test it**:
```bash
curl http://localhost:8080/health
# Response: {"status":"healthy","server":"asm-server","version":"1.0"}
```

See [DOCKER.md](DOCKER.md) for complete Docker documentation.



### On Linux:
```bash
# Build
make linux

# Or build and run
make run-linux
```

### On Windows:
```powershell
# Using GoLink
make windows

# Or using MSVC linker
make windows-msvc

# Run the server
.\server.exe
```

### Cross-compilation:
```bash
# Build Linux version from Windows (requires WSL or Linux tools)
make linux

# Build Windows version from Linux (requires NASM with Win64 support)
make windows
```

## Running the Server

The server listens on **port 8080** by default.

### Linux:
```bash
./server
```

### Windows:
```powershell
.\server.exe
```

You should see: `Server starting on port 8080...`

## API Endpoints

### 1. Root Endpoint - HTML Page
```bash
curl http://localhost:8080/
```
Returns a welcome HTML page with links to other endpoints.

### 2. Status Endpoint - JSON
```bash
curl http://localhost:8080/api/status
```
Returns:
```json
{"status":"ok","server":"asm-server","version":"1.0"}
```

### 3. Time Endpoint - JSON
```bash
curl http://localhost:8080/api/time
```
Returns:
```json
{"timestamp":1735876800}
```
The timestamp is Unix epoch time (seconds since January 1, 1970).

### 4. Health Check - JSON (for Docker/K8s)
```bash
curl http://localhost:8080/health
```
Returns:
```json
{"status":"healthy","server":"asm-server","version":"1.0"}
```
Used by Docker health checks and load balancers.

### 5. 404 Not Found
Any other path returns:
```json
{"error":"Not Found"}
```

## Production Features

### Logging

The server automatically logs to files:
- **Error Log**: `./error.log` (or `/var/log/asmserver-error.log`)
- **Access Log**: `./access.log` (or `/var/log/asmserver-access.log`)

View logs in real-time:
```bash
tail -f error.log
tail -f access.log

# Or with Docker:
docker-compose logs -f
```

### Health Monitoring

Use the `/health` endpoint for:
- Docker health checks ✅ 
- Kubernetes liveness/readiness probes
- Load balancer health monitoring
- Uptime monitoring services

### Resource Limits

Running in Docker provides automatic resource management:
- CPU limits
- Memory limits
- Automatic restarts
- Log rotation



## Testing

### Automated Testing:

**Linux**:
```bash
make test-linux
```

**Windows**:
```powershell
make test-windows
```

### Manual Testing:

Open your browser and navigate to:
- http://localhost:8080/
- http://localhost:8080/api/status
- http://localhost:8080/api/time

Or use `curl` / `Invoke-WebRequest`:

```bash
# Linux/Mac
curl http://localhost:8080/api/status

# Windows PowerShell
Invoke-WebRequest -Uri http://localhost:8080/api/status
```

## Architecture

### Platform Detection
The assembly code uses NASM preprocessor directives (`%ifdef LINUX` / `%ifdef WINDOWS`) to conditionally compile platform-specific code.

### Linux Implementation
- Uses direct system calls (syscall instruction)
- Socket syscalls: `socket`, `bind`, `listen`, `accept`, `read`, `write`, `close`
- No external dependencies

### Windows Implementation
- Uses Windows API via dynamic linking
- Winsock2 functions: `WSAStartup`, `socket`, `bind`, `listen`, `accept`, `recv`, `send`, `closesocket`
- Requires kernel32.dll and ws2_32.dll

### HTTP Protocol
- Parses GET requests
- Matches request paths to handlers
- Constructs proper HTTP/1.1 responses with headers
- Supports Content-Type (text/html, application/json)
- Includes Content-Length headers

## Project Structure

```
.
├── server.asm          # Main assembly source code
├── Makefile           # Build automation for both platforms
└── README.md          # This file
```

## Troubleshooting

### "command not found: nasm"
Install NASM assembler for your platform.

### "cannot find -lws2_32" (Windows)
Make sure you have GoLink or MSVC build tools installed and in your PATH.

### "Address already in use"
Port 8080 is already in use. Either:
- Stop the process using port 8080
- Modify the `PORT` constant in server.asm (line 57)

### Server builds but doesn't respond
- Check if firewall is blocking port 8080
- Verify the server is actually running (should print startup message)
- Try accessing from localhost: http://127.0.0.1:8080/

## Performance Notes

This is an educational/demonstration project. For production use, consider:
- Adding multi-threading/connection pooling
- Implementing proper error handling
- Adding request timeout handling
- Supporting more HTTP methods (POST, PUT, DELETE)
- Parsing HTTP headers and query parameters

## License

Free to use for educational purposes.

## Author

Created as a demonstration of low-level systems programming in assembly language.
