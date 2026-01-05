#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="${BACKUP_DIR:-$HOME/.claude/backups/database}"

GREEN="\033[0;32m"
YELLOW="\033[1;33m"
RED="\033[0;31m"
BLUE="\033[0;34m"
NC="\033[0m"

echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}  Database Restore Utility${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

if [[ ! -d "$BACKUP_DIR" ]] || [[ -z "$(ls -A "$BACKUP_DIR"/*.sql.gz 2>/dev/null)" ]]; then
    echo -e "${RED}✗${NC} No se encontraron backups en: $BACKUP_DIR"
    echo -e ""
    echo -e "Creá un backup primero con:"
    echo -e "  ${YELLOW}~/.claude/scripts/db-backup.sh${NC}"
    echo -e ""
    exit 1
fi

echo -e "${YELLOW}→${NC} Backups disponibles:"
echo ""
select BACKUP_FILE in "$BACKUP_DIR"/*.sql.gz "Cancelar"; do
    if [[ "$BACKUP_FILE" == "Cancelar" ]]; then
        echo -e "${YELLOW}Operación cancelada${NC}"
        exit 0
    fi
    
    if [[ -f "$BACKUP_FILE" ]]; then
        break
    else
        echo -e "${RED}Selección inválida${NC}"
    fi
done

echo ""
echo -e "${RED}⚠ ADVERTENCIA: Esto sobrescribirá la base de datos actual${NC}"
echo -e "${YELLOW}Backup seleccionado:${NC} $(basename "$BACKUP_FILE")"
echo ""
read -p "¿Estás seguro? (escribí 'SI' para confirmar): " CONFIRM

if [[ "$CONFIRM" != "SI" ]]; then
    echo -e "${YELLOW}Operación cancelada${NC}"
    exit 0
fi

echo ""

if [[ -n "${DATABASE_URL:-}" ]]; then
    echo -e "${YELLOW}→${NC} Restaurando a PostgreSQL..."
    
    TEMP_FILE="${BACKUP_FILE%.gz}"
    gunzip -c "$BACKUP_FILE" > "$TEMP_FILE"
    
    if command -v psql &> /dev/null; then
        psql "$DATABASE_URL" < "$TEMP_FILE"
        rm -f "$TEMP_FILE"
        
        echo -e "${GREEN}✓${NC} Base de datos restaurada exitosamente"
    else
        echo -e "${RED}✗${NC} psql no encontrado. Instalá PostgreSQL client:"
        echo -e "   ${YELLOW}brew install postgresql@16${NC}"
        rm -f "$TEMP_FILE"
        exit 1
    fi
    
elif [[ -n "${SUPABASE_DB_URL:-}" ]]; then
    echo -e "${YELLOW}→${NC} Restaurando a Supabase..."
    
    TEMP_FILE="${BACKUP_FILE%.gz}"
    gunzip -c "$BACKUP_FILE" > "$TEMP_FILE"
    
    if command -v supabase &> /dev/null; then
        supabase db reset --db-url "$SUPABASE_DB_URL"
        psql "$SUPABASE_DB_URL" < "$TEMP_FILE"
        rm -f "$TEMP_FILE"
        
        echo -e "${GREEN}✓${NC} Base de datos restaurada exitosamente"
    else
        echo -e "${RED}✗${NC} Supabase CLI no encontrada. Instalá con:"
        echo -e "   ${YELLOW}brew install supabase/tap/supabase${NC}"
        rm -f "$TEMP_FILE"
        exit 1
    fi
    
else
    echo -e "${RED}✗${NC} No se encontró DATABASE_URL ni SUPABASE_DB_URL"
    exit 1
fi

echo ""
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}✓ Restore completado exitosamente${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
