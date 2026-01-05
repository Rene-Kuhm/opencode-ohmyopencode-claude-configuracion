#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="${BACKUP_DIR:-$HOME/.claude/backups/database}"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

GREEN="\033[0;32m"
YELLOW="\033[1;33m"
RED="\033[0;31m"
NC="\033[0m"

echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}  Database Backup Utility${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

mkdir -p "$BACKUP_DIR"

if [[ -n "${DATABASE_URL:-}" ]]; then
    echo -e "${YELLOW}→${NC} Detectada DATABASE_URL, usando PostgreSQL..."
    
    DB_NAME=$(echo "$DATABASE_URL" | sed -E 's|.*/(.*)\?.*|\1|')
    BACKUP_FILE="$BACKUP_DIR/${DB_NAME}_${TIMESTAMP}.sql"
    
    echo -e "${YELLOW}→${NC} Creando backup: $BACKUP_FILE"
    
    if command -v pg_dump &> /dev/null; then
        pg_dump "$DATABASE_URL" > "$BACKUP_FILE"
        
        gzip "$BACKUP_FILE"
        BACKUP_FILE="${BACKUP_FILE}.gz"
        
        SIZE=$(du -h "$BACKUP_FILE" | cut -f1)
        echo -e "${GREEN}✓${NC} Backup creado: $BACKUP_FILE ($SIZE)"
    else
        echo -e "${RED}✗${NC} pg_dump no encontrado. Instalá PostgreSQL client:"
        echo -e "   ${YELLOW}brew install postgresql@16${NC}"
        exit 1
    fi
    
elif [[ -n "${SUPABASE_DB_URL:-}" ]]; then
    echo -e "${YELLOW}→${NC} Detectada SUPABASE_DB_URL..."
    
    DB_NAME="supabase"
    BACKUP_FILE="$BACKUP_DIR/${DB_NAME}_${TIMESTAMP}.sql"
    
    echo -e "${YELLOW}→${NC} Creando backup: $BACKUP_FILE"
    
    if command -v supabase &> /dev/null; then
        supabase db dump -f "$BACKUP_FILE"
        
        gzip "$BACKUP_FILE"
        BACKUP_FILE="${BACKUP_FILE}.gz"
        
        SIZE=$(du -h "$BACKUP_FILE" | cut -f1)
        echo -e "${GREEN}✓${NC} Backup creado: $BACKUP_FILE ($SIZE)"
    else
        echo -e "${RED}✗${NC} Supabase CLI no encontrada. Instalá con:"
        echo -e "   ${YELLOW}brew install supabase/tap/supabase${NC}"
        exit 1
    fi
    
else
    echo -e "${RED}✗${NC} No se encontró DATABASE_URL ni SUPABASE_DB_URL"
    echo -e ""
    echo -e "Configurá una de estas variables en ${YELLOW}.env${NC} o ${YELLOW}.zshrc.local${NC}:"
    echo -e ""
    echo -e "  ${YELLOW}export DATABASE_URL=\"postgresql://user:pass@host:5432/dbname\"${NC}"
    echo -e "  ${YELLOW}export SUPABASE_DB_URL=\"postgresql://...\"${NC}"
    echo -e ""
    exit 1
fi

echo ""
echo -e "${GREEN}→${NC} Limpiando backups antiguos (manteniendo últimos 10)..."
ls -t "$BACKUP_DIR"/*.sql.gz 2>/dev/null | tail -n +11 | xargs -r rm -f
echo -e "${GREEN}✓${NC} Limpieza completada"

echo ""
echo -e "${GREEN}→${NC} Backups disponibles en: ${YELLOW}$BACKUP_DIR${NC}"
ls -lh "$BACKUP_DIR" | tail -n +2

echo ""
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}✓ Backup completado exitosamente${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
