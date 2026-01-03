# Docker Deployment Guide

Complete guide for deploying the Assembly Web Server with Docker.

## Table of Contents
- [Quick Start](#quick-start)
- [Manual Deployment](#manual-deployment)
- [Production Deployment](#production-deployment)
- [Monitoring & Logs](#monitoring--logs)
- [Troubleshooting](#troubleshooting)

## Quick Start

The fastest way to get the server running with Docker:

```bash
# Make the deployment script executable
chmod +x deploy-docker.sh

# Deploy
./deploy-docker.sh
```

That's it! The server is now running at http://localhost:8080

## Manual Deployment

If you prefer to run Docker commands manually:

### Build the Image

```bash
docker-compose build
```

Or build manually:

```bash
docker build -t asmserver:latest .
```

### Run the Container

```bash
docker-compose up -d
```

Or run manually:

```bash
docker run -d \
  --name asmserver \
  -p 8080:8080 \
  -v $(pwd)/logs:/var/log/asmserver \
  --restart unless-stopped \
  asmserver:latest
```

### Check Status

```bash
docker-compose ps
docker-compose logs
```

## Production Deployment

### Environment-Specific Configuration

Create different docker-compose files for each environment:

**docker-compose.prod.yml**:
```yaml
version: '3.8'

services:
  asmserver:
    image: asmserver:${VERSION:-latest}
    container_name: asmserver-prod
    ports:
      - "8080:8080"
    volumes:
      - /var/log/asmserver:/var/log/asmserver
    restart: always
    healthcheck:
      test: ["CMD", "wget", "--no-verbose", "--tries=1", "--spider", "http://localhost:8080/health"]
      interval: 10s
      timeout: 3s
      retries: 5
    deploy:
      resources:
        limits:
          cpus: '4.0'
          memory: 1G
        reservations:
          cpus: '1.0'
          memory: 256M
```

Deploy:
```bash
docker-compose -f docker-compose.prod.yml up -d
```

### Load Balancing with NginxIf you need to scale, use Nginx as a reverse proxy:

**nginx.conf**:
```nginx
upstream asmserver_backend {
    least_conn;
    server asmserver1:8080;
    server asmserver2:8080;
    server asmserver3:8080;
}

server {
    listen 80;
    
    location / {
        proxy_pass http://asmserver_backend;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
    
    location /health {
        proxy_pass http://asmserver_backend/health;
        access_log off;
    }
}
```

**docker-compose-scaled.yml**:
```yaml
version: '3.8'

services:
  nginx:
    image: nginx:alpine
    ports:
      - "80:80"
    volumes:
      - ./nginx.conf:/etc/nginx/nginx.conf:ro
    depends_on:
      - asmserver1
      - asmserver2
      - asmserver3

  asmserver1:
    image: asmserver:latest
    restart: always

  asmserver2:
    image: asmserver:latest
    restart: always

  asmserver3:
    image: asmserver:latest
    restart: always
```

### Monitoring with Prometheus

The server exposes metrics (coming soon). Configure Prometheus to scrape:

**prometheus.yml**:
```yaml
scrape_configs:
  - job_name: 'asmserver'
    static_configs:
      - targets: ['asmserver:8080']
    metrics_path: '/metrics'
    scrape_interval: 15s
```

## Monitoring & Logs

### Viewing Logs

```bash
# Follow logs in real-time
docker-compose logs -f

# View last 100 lines
docker-compose logs --tail=100

# View specific service logs
docker logs asmserver

# Access logs are in ./logs directory
tail -f logs/access.log
tail -f logs/error.log
```

### Health Checks

The container includes automated health checks:

```bash
# Check container health
docker ps

# Manual health check
curl http://localhost:8080/health

# Expected response:
# {"status":"healthy","server":"asm-server","version":"1.0"}
```

### Resource Usage

Monitor resource consumption:

```bash
# CPU, Memory, Network stats
docker stats asmserver

# Detailed container info
docker inspect asmserver
```

## Troubleshooting

### Container Won't Start

**Check logs**:
```bash
docker-compose logs
docker logs asmserver
```

**Common issues**:
- Port 8080 already in use
  ```bash
  # Find what's using the port
  lsof -i :8080
  # Or change the port in docker-compose.yml
  ```

- Permission issues with log directory
  ```bash
  sudo chown -R 1001:1001 logs/
  ```

### Container Crashes

**Restart the container**:
```bash
docker-compose restart
```

**Check resource limits**:
```bash
docker stats
# Increase limits in docker-compose.yml if needed
```

### Health Check Fails

**Test manually**:
```bash
# Enter the container
docker exec -it asmserver sh

# Test locally
wget -O- http://localhost:8080/health
```

**Check if server is running**:
```bash
docker exec asmserver ps aux
```

### Performance Issues

**Check resource constraints**:
```yaml
deploy:
  resources:
    limits:
      cpus: '4.0'      # Increase if CPU-bound
      memory: 2G       # Increase if memory-bound
```

**Enable logging for performance analysis**:
```bash
# Monitor request times in access.log
tail -f logs/access.log
```

## Useful Commands

```bash
# Stop the server
docker-compose stop

# Start the server
docker-compose start

# Restart the server
docker-compose restart

# Remove containers (keeps images)
docker-compose down

# Remove containers and volumes
docker-compose down -v

# Remove everything including images
docker-compose down --rmi all -v

# Rebuild from scratch
docker-compose build --no-cache

# View running containers
docker ps

# View all containers (including stopped)
docker ps -a

# Execute command in container
docker exec -it asmserver sh

# Copy files from container
docker cp asmserver:/var/log/asmserver/error.log ./

# View container resource usage
docker stats asmserver
```

## CI/CD Integration

### GitHub Actions Example

**.github/workflows/docker.yml**:
```yaml
name: Docker Build and Push

on:
  push:
    branches: [ main ]
    tags: [ 'v*' ]

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Build image
        run: docker build -t asmserver:${{ github.sha }} .
      
      - name: Test
        run: |
          docker run -d -p 8080:8080 asmserver:${{ github.sha }}
          sleep 5
          curl -f http://localhost:8080/health || exit 1
      
      - name: Push to registry
        run: |
          echo "${{ secrets.DOCKER_PASSWORD }}" | docker login -u "${{ secrets.DOCKER_USERNAME }}" --password-stdin
          docker push asmserver:${{ github.sha }}
```

## Security Best Practices

1. **Run as non-root** ✅ (already configured)
2. **Read-only filesystem** (optional):
   ```yaml
   read_only: true
   tmpfs:
     - /tmp
   ```

3. **Drop capabilities**:
   ```yaml
   cap_drop:
     - ALL
   cap_add:
     - NET_BIND_SERVICE
   ```

4. **Use specific image tags** (not `latest` in production)

5. **Scan for vulnerabilities**:
   ```bash
   docker scan asmserver:latest
   ```

## Performance Tuning

### Docker Daemon Settings

**/etc/docker/daemon.json**:
```json
{
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "10m",
    "max-file": "3"
  },
  "storage-driver": "overlay2"
}
```

### Container Optimization

- Use multi-stage builds ✅ (already configured)
- Minimize image size ✅ (using Alpine)
- Set appropriate resource limits
- Enable health checks ✅ (already configured)

## Next Steps

- Set up monitoring with Prometheus + Grafana
- Configure log aggregation (ELK stack, Loki)
- Implement automated backups for logs
- Set up alerting for health check failures
- Deploy to Kubernetes for advanced orchestration
