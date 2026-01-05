#!/bin/bash
set -euo pipefail

GREEN="\033[0;32m"
YELLOW="\033[1;33m"
RED="\033[0;31m"
BLUE="\033[0;34m"
NC="\033[0m"

echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}  Quick Project Setup${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

if [[ ! -f "package.json" ]]; then
    echo -e "${RED}✗${NC} No estás en un proyecto Node.js (package.json no encontrado)"
    exit 1
fi

echo -e "${YELLOW}→${NC} Instalando dependencias..."

if command -v bun &> /dev/null; then
    bun install
elif command -v pnpm &> /dev/null; then
    pnpm install
else
    npm install
fi

echo -e "${GREEN}✓${NC} Dependencias instaladas"

if [[ ! -f ".env" ]] && [[ -f ".env.example" ]]; then
    echo ""
    echo -e "${YELLOW}→${NC} Copiando .env.example a .env..."
    cp .env.example .env
    echo -e "${GREEN}✓${NC} .env creado (recordá configurar las variables)"
fi

if [[ -f "prisma/schema.prisma" ]]; then
    echo ""
    echo -e "${YELLOW}→${NC} Configurando Prisma..."
    npx prisma generate
    npx prisma db push
    
    if [[ -f "prisma/seed.ts" ]]; then
        npx prisma db seed
    fi
    
    echo -e "${GREEN}✓${NC} Prisma configurado"
fi

if [[ -f "drizzle.config.ts" ]]; then
    echo ""
    echo -e "${YELLOW}→${NC} Configurando Drizzle..."
    npx drizzle-kit push
    echo -e "${GREEN}✓${NC} Drizzle configurado"
fi

if [[ ! -d ".git" ]]; then
    echo ""
    echo -e "${YELLOW}→${NC} Inicializando Git..."
    git init
    git add .
    git commit -m "chore: initial commit"
    echo -e "${GREEN}✓${NC} Git inicializado"
fi

echo ""
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}✓ Setup completado${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo -e "${YELLOW}Siguiente paso:${NC} Iniciá el servidor con:"

PKG_MANAGER="npm"
if command -v bun &> /dev/null; then
    PKG_MANAGER="bun"
elif command -v pnpm &> /dev/null; then
    PKG_MANAGER="pnpm"
fi

echo -e "  ${BLUE}$PKG_MANAGER dev${NC}"
echo ""
