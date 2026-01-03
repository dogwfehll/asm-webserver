#!/bin/bash
# Docker deployment script for Assembly Web Server

set -e

echo "================================================"
echo " Assembly Web Server - Docker Deployment"
echo "================================================"
echo ""

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Function to print colored output
print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

print_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    print_error "Docker is not installed. Please install Docker first."
    exit 1
fi

print_success "Docker is installed"

# Check if Docker Compose is installed
if ! command -v docker-compose &> /dev/null; then
    print_error "Docker Compose is not installed. Please install Docker Compose first."
    exit 1
fi

print_success "Docker Compose is installed"

# Create logs directory
mkdir -p logs
print_success "Created logs directory"

# Build the image
print_info "Building Docker image..."
docker-compose build

if [ $? -eq 0 ]; then
    print_success "Docker image built successfully"
else
    print_error "Failed to build Docker image"
    exit 1
fi

# Start the container
print_info "Starting container..."
docker-compose up -d

if [ $? -eq 0 ]; then
    print_success "Container started successfully"
else
    print_error "Failed to start container"
    exit 1
fi

# Wait for server to be ready
print_info "Waiting for server to be ready..."
sleep 3

# Check health
print_info "Checking server health..."
if curl -sf http://localhost:8080/health > /dev/null 2>&1; then
    print_success "Server is healthy!"
else
    print_error "Server health check failed"
    print_info "Check logs with: docker-compose logs"
    exit 1
fi

echo ""
echo "================================================"
echo -e "${GREEN}Server deployed successfully!${NC}"
echo "================================================"
echo ""
echo "Server is running on: http://localhost:8080"
echo ""
echo "Available endpoints:"
echo "  - http://localhost:8080/           (HTML welcome page)"
echo "  - http://localhost:8080/api/status (JSON status)"
echo "  - http://localhost:8080/api/time   (JSON timestamp)"
echo "  - http://localhost:8080/health     (Health check)"
echo ""
echo "Useful commands:"
echo "  - View logs:        docker-compose logs -f"
echo "  - Stop server:      docker-compose stop"
echo "  - Restart server:   docker-compose restart"
echo "  - Remove container: docker-compose down"
echo ""
