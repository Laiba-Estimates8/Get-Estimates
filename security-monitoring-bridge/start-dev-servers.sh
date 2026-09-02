#!/bin/bash

# 🚀 Get Estimates - Development Server Startup Script
# This script starts both Backend and Dashboard servers in separate processes

set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKEND_DIR="$PROJECT_ROOT/apps/backend"
DASHBOARD_DIR="$PROJECT_ROOT/apps/dashboard"
PIDS=()

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${BLUE}╔════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║   Get Estimates - Dev Server Startup      ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════╝${NC}"
echo ""

# Check if Node.js is installed
if ! command -v node &> /dev/null; then
    echo -e "${RED}❌ Node.js is not installed!${NC}"
    echo ""
    echo "Please install Node.js 20+ from: https://nodejs.org"
    exit 1
fi

NODE_VERSION=$(node --version)
echo -e "${GREEN}✓ Node.js found: $NODE_VERSION${NC}"

# Check if npm is installed
if ! command -v npm &> /dev/null; then
    echo -e "${RED}❌ npm is not installed!${NC}"
    exit 1
fi

NPM_VERSION=$(npm --version)
echo -e "${GREEN}✓ npm found: $NPM_VERSION${NC}"
echo ""

# Function to install dependencies
install_dependencies() {
    local dir=$1
    local name=$2

    echo -e "${BLUE}📦 Installing $name dependencies...${NC}"
    cd "$dir"
    npm ci
    cd "$PROJECT_ROOT"
    echo -e "${GREEN}✓ $name dependencies installed${NC}"
    echo ""
}

# Function to start server
start_server() {
    local dir=$1
    local name=$2
    local port=$3
    local script=$4

    echo -e "${BLUE}🚀 Starting $name...${NC}"
    cd "$dir"
    echo -e "${YELLOW}   Command: npm run $script${NC}"
    echo -e "${YELLOW}   Port: $port${NC}"
    echo -e "${YELLOW}   Location: $dir${NC}"
    echo ""

    # Start in background
    npm run $script &
    SERVER_PID=$!
    PIDS+=("$SERVER_PID")
    echo -e "${GREEN}✓ $name started (PID: $SERVER_PID)${NC}"
    echo ""
}

echo -e "${BLUE}════════════════════════════════════════════${NC}"
echo -e "${BLUE}Step 1: Installing Dependencies${NC}"
echo -e "${BLUE}════════════════════════════════════════════${NC}"
echo ""

# Install backend dependencies
install_dependencies "$BACKEND_DIR" "Backend API"

# Install dashboard dependencies
install_dependencies "$DASHBOARD_DIR" "Dashboard"

echo -e "${BLUE}════════════════════════════════════════════${NC}"
echo -e "${BLUE}Step 2: Starting Development Servers${NC}"
echo -e "${BLUE}════════════════════════════════════════════${NC}"
echo ""

# Start backend
start_server "$BACKEND_DIR" "Backend API" "8080" "dev"

# Wait a moment
sleep 2

# Start dashboard
start_server "$DASHBOARD_DIR" "Dashboard" "3000" "dev"

echo -e "${BLUE}════════════════════════════════════════════${NC}"
echo -e "${GREEN}✓ Both servers are now running!${NC}"
echo -e "${BLUE}════════════════════════════════════════════${NC}"
echo ""

echo -e "${GREEN}📍 Backend API:${NC}"
echo -e "${YELLOW}   http://localhost:8080${NC}"
echo -e "${YELLOW}   http://localhost:8080/health${NC}"
echo ""

echo -e "${GREEN}📍 Dashboard:${NC}"
echo -e "${YELLOW}   http://localhost:3000${NC}"
echo ""

echo -e "${BLUE}════════════════════════════════════════════${NC}"
echo -e "${YELLOW}⏸  Servers are running. Press Ctrl+C to stop.${NC}"
echo -e "${BLUE}════════════════════════════════════════════${NC}"
echo ""

cleanup() {
    for pid in "${PIDS[@]}"; do
        kill "$pid" 2>/dev/null || true
    done
}
trap cleanup EXIT INT TERM

# Wait for all background processes
wait
