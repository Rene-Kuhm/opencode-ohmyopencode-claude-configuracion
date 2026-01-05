#!/bin/bash
set -euo pipefail

GREEN="\033[0;32m"
YELLOW="\033[1;33m"
RED="\033[0;31m"
BLUE="\033[0;34m"
NC="\033[0m"

echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}  Development Environment Reset${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

echo -e "${RED}⚠ ADVERTENCIA: Esto reseteará tu entorno de desarrollo${NC}"
echo -e "${YELLOW}Se eliminarán:${NC}"
echo -e "  • node_modules/"
echo -e "  • .next/, dist/, build/"
echo -e "  • *.log files"
echo -e "  • Database (si confirmás)"
echo ""
read -p "¿Continuar? (escribí 'SI' para confirmar): " CONFIRM

if [[ "$CONFIRM" != "SI" ]]; then
    echo -e "${YELLOW}Operación cancelada${NC}"
    exit 0
fi

echo ""
echo -e "${YELLOW}→${NC} Limpiando dependencias..."
rm -rf node_modules .next dist build out .turbo

echo -e "${YELLOW}→${NC} Limpiando logs..."
find . -name "*.log" -type f -delete 2>/dev/null || true

echo -e "${YELLOW}→${NC} Limpiando cache..."
rm -rf .cache .parcel-cache .vite

if [[ -f "package.json" ]]; then
    echo ""
    read -p "¿Reinstalar dependencias? (s/N): " REINSTALL
    
    if [[ "$REINSTALL" =~ ^[Ss]$ ]]; then
        echo -e "${YELLOW}→${NC} Reinstalando dependencias..."
        
        if command -v bun &> /dev/null && [[ -f "bun.lockb" ]]; then
            bun install
        elif command -v pnpm &> /dev/null && [[ -f "pnpm-lock.yaml" ]]; then
            pnpm install
        elif [[ -f "package-lock.json" ]]; then
            npm install
        else
            echo -e "${YELLOW}No se detectó lock file, usando npm...${NC}"
            npm install
        fi
    fi
fi

echo ""
read -p "¿Resetear base de datos? (s/N): " RESET_DB

if [[ "$RESET_DB" =~ ^[Ss]$ ]]; then
    if [[ -f "prisma/schema.prisma" ]]; then
        echo -e "${YELLOW}→${NC} Reseteando Prisma..."
        npx prisma migrate reset --force
        npx prisma db push
        
        if [[ -f "prisma/seed.ts" ]]; then
            echo -e "${YELLOW}→${NC} Ejecutando seed..."
            npx prisma db seed
        fi
        
    elif [[ -f "drizzle.config.ts" ]]; then
        echo -e "${YELLOW}→${NC} Reseteando Drizzle..."
        npx drizzle-kit push
        
    else
        echo -e "${YELLOW}ℹ${NC}  No se detectó ORM, saltando reset de DB"
    fi
fi

echo ""
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}✓ Reset completado${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo -e "${YELLOW}Siguiente paso:${NC} Iniciá el servidor con:"
echo -e "  ${BLUE}bun dev${NC} o ${BLUE}pnpm dev${NC}"
echo ""
