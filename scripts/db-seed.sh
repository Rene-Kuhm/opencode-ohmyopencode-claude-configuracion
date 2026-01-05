#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

GREEN="\033[0;32m"
YELLOW="\033[1;33m"
RED="\033[0;31m"
BLUE="\033[0;34m"
NC="\033[0m"

echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}  Database Seed Utility${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

if [[ -f "prisma/seed.ts" ]]; then
    echo -e "${YELLOW}→${NC} Encontrado Prisma seed script..."
    
    if command -v bun &> /dev/null; then
        bun prisma db seed
    elif command -v pnpm &> /dev/null; then
        pnpm prisma db seed
    elif command -v npm &> /dev/null; then
        npm run prisma:seed 2>/dev/null || npx prisma db seed
    else
        echo -e "${RED}✗${NC} No se encontró package manager (bun/pnpm/npm)"
        exit 1
    fi
    
    echo -e "${GREEN}✓${NC} Seed con Prisma completado"
    
elif [[ -f "drizzle/seed.ts" ]]; then
    echo -e "${YELLOW}→${NC} Encontrado Drizzle seed script..."
    
    if command -v bun &> /dev/null; then
        bun drizzle/seed.ts
    elif command -v tsx &> /dev/null; then
        tsx drizzle/seed.ts
    else
        echo -e "${RED}✗${NC} Necesitás bun o tsx para ejecutar el seed"
        echo -e "   ${YELLOW}brew install bun${NC}"
        exit 1
    fi
    
    echo -e "${GREEN}✓${NC} Seed con Drizzle completado"
    
elif [[ -f "supabase/seed.sql" ]]; then
    echo -e "${YELLOW}→${NC} Encontrado Supabase seed SQL..."
    
    if [[ -z "${SUPABASE_DB_URL:-}" ]] && [[ -z "${DATABASE_URL:-}" ]]; then
        echo -e "${RED}✗${NC} Configurá SUPABASE_DB_URL o DATABASE_URL"
        exit 1
    fi
    
    DB_URL="${SUPABASE_DB_URL:-$DATABASE_URL}"
    
    if command -v psql &> /dev/null; then
        psql "$DB_URL" < supabase/seed.sql
        echo -e "${GREEN}✓${NC} Seed con Supabase completado"
    else
        echo -e "${RED}✗${NC} psql no encontrado"
        echo -e "   ${YELLOW}brew install postgresql@16${NC}"
        exit 1
    fi
    
elif [[ -f "seeds/data.sql" ]]; then
    echo -e "${YELLOW}→${NC} Encontrado archivo de seed genérico..."
    
    if [[ -z "${DATABASE_URL:-}" ]]; then
        echo -e "${RED}✗${NC} Configurá DATABASE_URL"
        exit 1
    fi
    
    if command -v psql &> /dev/null; then
        psql "$DATABASE_URL" < seeds/data.sql
        echo -e "${GREEN}✓${NC} Seed completado"
    else
        echo -e "${RED}✗${NC} psql no encontrado"
        echo -e "   ${YELLOW}brew install postgresql@16${NC}"
        exit 1
    fi
    
else
    echo -e "${YELLOW}ℹ${NC}  No se encontró ningún archivo de seed en las ubicaciones esperadas:"
    echo -e ""
    echo -e "  • ${YELLOW}prisma/seed.ts${NC} (Prisma)"
    echo -e "  • ${YELLOW}drizzle/seed.ts${NC} (Drizzle)"
    echo -e "  • ${YELLOW}supabase/seed.sql${NC} (Supabase)"
    echo -e "  • ${YELLOW}seeds/data.sql${NC} (Genérico)"
    echo -e ""
    echo -e "Creá uno de estos archivos según tu ORM/stack."
    echo -e ""
    exit 1
fi

echo ""
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}✓ Seed completado exitosamente${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
