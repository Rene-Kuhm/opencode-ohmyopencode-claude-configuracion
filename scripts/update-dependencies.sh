#!/bin/bash
set -euo pipefail

GREEN="\033[0;32m"
YELLOW="\033[1;33m"
RED="\033[0;31m"
BLUE="\033[0;34m"
NC="\033[0m"

echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}  Dependency Update Utility${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

if [[ ! -f "package.json" ]]; then
    echo -e "${RED}✗${NC} package.json no encontrado"
    exit 1
fi

determine_package_manager() {
    if [[ -f "bun.lockb" ]]; then
        echo "bun"
    elif [[ -f "pnpm-lock.yaml" ]]; then
        echo "pnpm"
    else
        echo "npm"
    fi
}

PKG_MANAGER=$(determine_package_manager)
echo -e "${YELLOW}→${NC} Package manager detectado: ${BLUE}$PKG_MANAGER${NC}"
echo ""

echo -e "${YELLOW}→${NC} Actualizando dependencias..."

case "$PKG_MANAGER" in
    "bun")
        bun update
        ;;
    "pnpm")
        pnpm update --latest
        ;;
    *)
        npm update
        ;;
esac

echo -e "${GREEN}✓${NC} Dependencias actualizadas"

echo ""
echo -e "${YELLOW}→${NC} Verificando paquetes desactualizados..."

case "$PKG_MANAGER" in
    "bun")
        bun outdated || echo -e "${GREEN}✓${NC} Todo está al día"
        ;;
    "pnpm")
        pnpm outdated || echo -e "${GREEN}✓${NC} Todo está al día"
        ;;
    *)
        npm outdated || echo -e "${GREEN}✓${NC} Todo está al día"
        ;;
esac

echo ""
echo -e "${YELLOW}→${NC} Ejecutando tests para verificar compatibilidad..."

if [[ -f "package.json" ]]; then
    if npm run --silent test &>/dev/null; then
        case "$PKG_MANAGER" in
            "bun")
                bun test || {
                    echo -e "${RED}✗${NC} Tests fallaron después de actualización"
                    echo -e "${YELLOW}ℹ${NC}  Podés necesitar ajustar las versiones"
                    exit 1
                }
                ;;
            "pnpm")
                pnpm test || {
                    echo -e "${RED}✗${NC} Tests fallaron después de actualización"
                    exit 1
                }
                ;;
            *)
                npm test || {
                    echo -e "${RED}✗${NC} Tests fallaron después de actualización"
                    exit 1
                }
                ;;
        esac
        echo -e "${GREEN}✓${NC} Tests pasaron correctamente"
    else
        echo -e "${YELLOW}ℹ${NC}  No se encontró script de tests"
    fi
fi

echo ""
echo -e "${YELLOW}→${NC} Verificando security vulnerabilities..."

case "$PKG_MANAGER" in
    "bun")
        bun audit || echo -e "${YELLOW}ℹ${NC}  Hay vulnerabilidades que necesitan atención"
        ;;
    "pnpm")
        pnpm audit || echo -e "${YELLOW}ℹ${NC}  Hay vulnerabilidades que necesitan atención"
        ;;
    *)
        npm audit || echo -e "${YELLOW}ℹ${NC}  Hay vulnerabilidades que necesitan atención"
        ;;
esac

echo ""
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}✓ Actualización de dependencias completada${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

read -p "¿Crear commit con los cambios? (s/N): " COMMIT

if [[ "$COMMIT" =~ ^[Ss]$ ]]; then
    if [[ -d ".git" ]]; then
        git add package*.json *.lock* 2>/dev/null || true
        git commit -m "chore: update dependencies"
        echo -e "${GREEN}✓${NC} Commit creado"
    else
        echo -e "${YELLOW}ℹ${NC}  No estás en un repositorio Git"
    fi
fi
