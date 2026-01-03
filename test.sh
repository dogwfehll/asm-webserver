#!/bin/bash
# Test script for validating server functionality

set -e

BASE_URL="http://localhost:8080"
PASSED=0
FAILED=0

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

test_endpoint() {
    local name=$1
    local path=$2
    local expected_status=$3
    
    echo -n "Testing $name... "
    
    status=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL$path")
    
    if [ "$status" == "$expected_status" ]; then
        echo -e "${GREEN}PASS${NC} (HTTP $status)"
        ((PASSED++))
    else
        echo -e "${RED}FAIL${NC} (Expected HTTP $expected_status, got $status)"
        ((FAILED++))
    fi
}

test_json_response() {
    local name=$1
    local path=$2
    local json_field=$3
    
    echo -n "Testing $name JSON... "
    
    response=$(curl -s "$BASE_URL$path")
    
    if echo "$response" | grep -q "$json_field"; then
        echo -e "${GREEN}PASS${NC}"
        ((PASSED++))
    else
        echo -e "${RED}FAIL${NC} (Missing field: $json_field)"
        echo "Response: $response"
        ((FAILED++))
    fi
}

echo "=========================================="
echo " Assembly Web Server - Test Suite"
echo "=========================================="
echo ""

# Test HTTP endpoints
test_endpoint "Root endpoint" "/" "200"
test_endpoint "Status API" "/api/status" "200"
test_endpoint "Time API" "/api/time" "200"
test_endpoint "Health endpoint" "/health" "200"
test_endpoint "404 Not Found" "/nonexistent" "404"

echo ""

# Test JSON responses
test_json_response "Status JSON" "/api/status" '"status"'
test_json_response "Time JSON" "/api/time" '"timestamp"'
test_json_response "Health JSON" "/health" '"status"'

echo ""
echo "=========================================="
echo " Results: $PASSED passed, $FAILED failed"
echo "=========================================="

if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}All tests passed!${NC}"
    exit 0
else
    echo -e "${RED}Some tests failed!${NC}"
    exit 1
fi
