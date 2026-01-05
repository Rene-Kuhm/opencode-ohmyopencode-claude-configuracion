#!/bin/bash
set -euo pipefail

GREEN="\033[0;32m"
YELLOW="\033[1;33m"
RED="\033[0;31m"
NC="\033[0m"

echo -e "${GREEN}→${NC} Pre-commit validation (solo dev mode)..."
echo ""

ERRORS=0

check_files_changed() {
    if ! git diff --cached --name-only | head -n1 | grep -q .; then
        echo -e "${YELLOW}ℹ${NC}  No hay archivos stagged"
        return 0
    fi
}

check_typescript() {
    echo -e "${YELLOW}→${NC} TypeScript check..."
    
    if [[ -f "tsconfig.json" ]]; then
        if command -v bun &> /dev/null; then
            bun run typecheck 2>/dev/null || bun run tsc --noEmit 2>/dev/null || {
                echo -e "${RED}✗${NC} TypeScript errors encontrados"
                ((ERRORS++))
            }
        elif [[ -f "package.json" ]] && npm run typecheck &>/dev/null; then
            npm run typecheck || {
                echo -e "${RED}✗${NC} TypeScript errors encontrados"
                ((ERRORS++))
            }
        else
            echo -e "${YELLOW}ℹ${NC}  No se encontró script typecheck"
        fi
    fi
}

check_lint() {
    echo -e "${YELLOW}→${NC} Linting check..."
    
    if [[ -f "biome.json" ]]; then
        if command -v biome &> /dev/null; then
            biome check --no-errors-on-unmatched || ((ERRORS++))
        else
            echo -e "${YELLOW}ℹ${NC}  Biome no instalado"
        fi
    elif [[ -f ".eslintrc.js" ]] || [[ -f ".eslintrc.json" ]]; then
        if command -v eslint &> /dev/null; then
            npx eslint . --max-warnings 0 || ((ERRORS++))
        else
            echo -e "${YELLOW}ℹ${NC}  ESLint no disponible"
        fi
    fi
}

check_tests() {
    echo -e "${YELLOW}→${NC} Test check..."
    
    if [[ -f "package.json" ]]; then
        TEST_SCRIPTS=("test" "test:unit" "vitest")
        
        for script in "${TEST_SCRIPTS[@]}"; do
            if npm run --silent "$script" 2>/dev/null | grep -q "$script"; then
                echo -e "${YELLOW}ℹ${NC}  Ejecutando: npm run $script"
                npm run "$script" || ((ERRORS++))
                return 0
            fi
        done
        
        echo -e "${YELLOW}ℹ${NC}  No se encontró script de tests"
    fi
}

check_large_files() {
    echo -e "${YELLOW}→${NC} Checking large files..."
    
    LARGE_FILES=$(git diff --cached --name-only | xargs ls -la 2>/dev/null | awk '$5 > 1048576 { print $9 }')
    
    if [[ -n "$LARGE_FILES" ]]; then
        echo -e "${YELLOW}⚠${NC}  Archivos grandes detectados:"
        echo "$LARGE_FILES" | sed 's/^/  /'
        echo ""
    fi
}

check_secrets() {
    echo -e "${YELLOW}→${NC} Checking secrets..."
    
    SECRETS_PATTERN="(password|secret|key|token|api_key|private_key).*(=|:).*(\"|').*(\"|')|[A-Z0-9]{20,}"
    
    if git diff --cached --text | grep -iE "$SECRETS_PATTERN" | head -n1 | grep -q .; then
        echo -e "${RED}✗${NC} Posibles secrets detectados en el commit"
        echo -e "${YELLOW}ℹ${NC}  Revisá los archivos stagged antes de continuar"
        ((ERRORS++))
    fi
}

check_package_lock() {
    echo -e "${YELLOW}→${NC} Checking package-lock consistency..."
    
    if [[ -f "package-lock.json" ]] && git diff --cached --name-only | grep -q "package.json"; then
        if ! git diff --cached --name-only | grep -q "package-lock.json"; then
            echo -e "${YELLOW}⚠${NC}  Cambiaste package.json pero no package-lock.json"
            echo -e "${YELLOW}ℹ${NC}  Ejecutá: npm install (o pnpm/bun install)"
        fi
    fi
}

check_files_changed
check_typescript
check_lint
check_tests
check_large_files
check_secrets
check_package_lock

echo ""

if [[ $ERRORS -gt 0 ]]; then
    echo -e "${RED}✗${NC} Pre-commit validation falló con $ERRORS errores"
    echo ""
    echo -e "${YELLOW}Para forzar el commit (no recomendado):${NC}"
    echo -e "  ${RED}git commit --no-verify${NC}"
    exit 1
else
    echo -e "${GREEN}✓${NC} Pre-commit validation passed"
    exit 0
fi