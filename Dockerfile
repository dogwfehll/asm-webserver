# Multi-stage Dockerfile for Assembly Web Server
# Stage 1: Build
FROM alpine:latest AS builder

# Install build dependencies
RUN apk add --no-cache nasm binutils

# Create build directory
WORKDIR /build

# Copy source files
COPY server.asm .

# Build the server
RUN nasm -f elf64 -D LINUX server.asm -o server.o && \
    ld server.o -o server && \
    chmod +x server

# Stage 2: Runtime
FROM alpine:latest

# Install runtime dependencies (if any - none for this static binary)
RUN apk add --no-cache ca-certificates

# Create non-root user for security
RUN addgroup -g 1001 asmserver && \
    adduser -D -u 1001 -G asmserver asmserver

# Create log directory
RUN mkdir -p /var/log/asmserver && \
    chown -R asmserver:asmserver /var/log/asmserver

# Copy binary from builder
COPY --from=builder /build/server /usr/local/bin/server

# Switch to non-root user
USER asmserver

# Expose port
EXPOSE 8080

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget --no-verbose --tries=1 --spider http://localhost:8080/health || exit 1

# Run the server
CMD ["/usr/local/bin/server"]
