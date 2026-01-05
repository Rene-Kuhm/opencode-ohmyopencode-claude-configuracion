#!/bin/bash
set -euo pipefail

GREEN="\033[0;32m"
YELLOW="\033[1;33m"
RED="\033[0;31m"
BLUE="\033[0;34m"
NC="\033[0m"

echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}  Development Environment Health Check${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

check_command() {
    local cmd=$1
    local name=$2
    local required=${3:-false}
    
    if command -v "$cmd" &> /dev/null; then
        local version=$("$cmd" --version 2>&1 | head -n1)
        echo -e "${GREEN}✓${NC} $name: $version"
        return 0
    else
        if [[ "$required" == "true" ]]; then
            echo -e "${RED}✗${NC} $name: No instalado (REQUERIDO)"
            return 1
        else
            echo -e "${YELLOW}⚠${NC} $name: No instalado (opcional)"
            return 0
        fi
    fi
}

echo -e "${YELLOW}→${NC} Verificando herramientas de desarrollo..."
echo ""

ERRORS=0

check_command "node" "Node.js" true || ((ERRORS++))
check_command "git" "Git" true || ((ERRORS++))
check_command "bun" "Bun"
check_command "pnpm" "pnpm"
check_command "npm" "npm"
check_command "docker" "Docker"
check_command "psql" "PostgreSQL Client"
check_command "gh" "GitHub CLI"
check_command "biome" "Biome"

echo ""
echo -e "${YELLOW}→${NC} Verificando proyecto actual..."
echo ""

if [[ -f "package.json" ]]; then
    echo -e "${GREEN}✓${NC} package.json encontrado"
    
    PKG_MANAGER="npm"
    if [[ -f "bun.lockb" ]]; then
        PKG_MANAGER="bun"
    elif [[ -f "pnpm-lock.yaml" ]]; then
        PKG_MANAGER="pnpm"
    elif [[ -f "package-lock.json" ]]; then
        PKG_MANAGER="npm"
    fi
    echo -e "${BLUE}  Package manager:${NC} $PKG_MANAGER"
    
    if [[ -d "node_modules" ]]; then
        echo -e "${GREEN}✓${NC} node_modules existe"
    else
        echo -e "${YELLOW}⚠${NC} node_modules no existe (ejecutá: $PKG_MANAGER install)"
    fi
else
    echo -e "${YELLOW}ℹ${NC}  No estás en un proyecto Node.js"
fi

if [[ -d ".git" ]]; then
    echo -e "${GREEN}✓${NC} Repositorio Git inicializado"
    
    BRANCH=$(git branch --show-current 2>/dev/null || echo "unknown")
    echo -e "${BLUE}  Branch actual:${NC} $BRANCH"
    
    UNCOMMITTED=$(git status --short 2>/dev/null | wc -l | tr -d ' ')
    if [[ "$UNCOMMITTED" -gt 0 ]]; then
        echo -e "${YELLOW}⚠${NC} Hay $UNCOMMITTED archivos sin commitear"
    else
        echo -e "${GREEN}✓${NC} Working tree limpio"
    fi
else
    echo -e "${YELLOW}ℹ${NC}  No estás en un repositorio Git"
fi

echo ""
echo -e "${YELLOW}→${NC} Verificando archivos de configuración..."
echo ""

check_file() {
    local file=$1
    local name=$2
    
    if [[ -f "$file" ]]; then
        echo -e "${GREEN}✓${NC} $name"
    else
        echo -e "${YELLOW}⚠${NC} $name (no encontrado)"
    fi
}

check_file ".env" ".env"
check_file ".env.local" ".env.local"
check_file "tsconfig.json" "TypeScript config"
check_file "biome.json" "Biome config"
check_file ".gitignore" ".gitignore"

echo ""
echo -e "${YELLOW}→${NC} Verificando puertos..."
echo ""

check_port() {
    local port=$1
    local name=$2
    
    if lsof -Pi :$port -sTCP:LISTEN -t >/dev/null 2>&1; then
        local pid=$(lsof -Pi :$port -sTCP:LISTEN -t)
        echo -e "${YELLOW}⚠${NC} Puerto $port ($name): EN USO (PID: $pid)"
    else
        echo -e "${GREEN}✓${NC} Puerto $port ($name): Disponible"
    fi
}

check_port 3000 "Next.js/Vite"
check_port 5173 "Vite"
check_port 8080 "Backend"
check_port 5432 "PostgreSQL"

echo ""

if [[ $ERRORS -gt 0 ]]; then
    echo -e "${RED}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${RED}✗ Health check completado con $ERRORS errores${NC}"
    echo -e "${RED}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    exit 1
else
    echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${GREEN}✓ Health check OK - Todo listo para desarrollar${NC}"
    echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
fi

echo ""
