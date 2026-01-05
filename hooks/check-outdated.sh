#!/usr/bin/env bash
set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

PROJECT_DIR="${CLAUDE_PROJECT_DIR:-$(pwd)}"

if [[ ! -f "$PROJECT_DIR/package.json" ]]; then
    echo -e "${YELLOW}No package.json found, skipping version check${NC}" >&2
    exit 0
fi

if [[ -f "$PROJECT_DIR/pnpm-lock.yaml" ]]; then
    PM="pnpm"
elif [[ -f "$PROJECT_DIR/bun.lockb" ]]; then
    PM="bun"
else
    PM="npm"
fi

echo -e "${BLUE}Checking for outdated dependencies...${NC}" >&2

OUTDATED_OUTPUT=$(mktemp)

if [[ "$PM" == "pnpm" ]]; then
    pnpm outdated --format json > "$OUTDATED_OUTPUT" 2>/dev/null || true
elif [[ "$PM" == "bun" ]]; then
    bun outdated 2>&1 | tee "$OUTDATED_OUTPUT" >&2
elif [[ "$PM" == "npm" ]]; then
    npm outdated --json > "$OUTDATED_OUTPUT" 2>/dev/null || true
fi

if [[ ! -s "$OUTDATED_OUTPUT" ]]; then
    echo -e "${GREEN}✓ All dependencies are up to date${NC}" >&2
    rm "$OUTDATED_OUTPUT"
    exit 0
fi

MAJOR_UPDATES=0
MINOR_UPDATES=0
PATCH_UPDATES=0

if [[ "$PM" == "pnpm" ]] || [[ "$PM" == "npm" ]]; then
    while IFS= read -r line; do
        PACKAGE=$(echo "$line" | jq -r '.package // .name')
        CURRENT=$(echo "$line" | jq -r '.current')
        LATEST=$(echo "$line" | jq -r '.latest')
        
        if [[ -z "$PACKAGE" ]] || [[ "$PACKAGE" == "null" ]]; then
            continue
        fi
        
        CURRENT_MAJOR=$(echo "$CURRENT" | cut -d. -f1 | tr -d 'v^~')
        LATEST_MAJOR=$(echo "$LATEST" | cut -d. -f1 | tr -d 'v^~')
        
        CURRENT_MINOR=$(echo "$CURRENT" | cut -d. -f2)
        LATEST_MINOR=$(echo "$LATEST" | cut -d. -f2)
        
        if [[ "$LATEST_MAJOR" -gt "$CURRENT_MAJOR" ]]; then
            echo -e "${RED}⬆ MAJOR: $PACKAGE $CURRENT → $LATEST${NC}" >&2
            MAJOR_UPDATES=$((MAJOR_UPDATES + 1))
        elif [[ "$LATEST_MINOR" -gt "$CURRENT_MINOR" ]]; then
            echo -e "${YELLOW}⬆ MINOR: $PACKAGE $CURRENT → $LATEST${NC}" >&2
            MINOR_UPDATES=$((MINOR_UPDATES + 1))
        else
            echo -e "${GREEN}⬆ PATCH: $PACKAGE $CURRENT → $LATEST${NC}" >&2
            PATCH_UPDATES=$((PATCH_UPDATES + 1))
        fi
    done < <(cat "$OUTDATED_OUTPUT" | jq -c '.[]' 2>/dev/null || echo "")
fi

rm "$OUTDATED_OUTPUT"

echo -e "\n${BLUE}=== SUMMARY ===${NC}" >&2
echo -e "Major updates: ${RED}$MAJOR_UPDATES${NC}" >&2
echo -e "Minor updates: ${YELLOW}$MINOR_UPDATES${NC}" >&2
echo -e "Patch updates: ${GREEN}$PATCH_UPDATES${NC}" >&2

TOTAL_UPDATES=$((MAJOR_UPDATES + MINOR_UPDATES + PATCH_UPDATES))

if [[ $TOTAL_UPDATES -gt 0 ]]; then
    echo -e "\n${YELLOW}Run '$PM outdated' for full details${NC}" >&2
    echo -e "${YELLOW}Run '$PM update' to update packages${NC}" >&2
    
    if [[ $MAJOR_UPDATES -gt 0 ]]; then
        echo -e "\n${RED}⚠ $MAJOR_UPDATES major update(s) available${NC}" >&2
        echo -e "${RED}Review breaking changes before updating${NC}" >&2
    fi
fi

if [[ $MAJOR_UPDATES -ge 3 ]]; then
    echo -e "\n${RED}⚠ WARNING: Many major updates available${NC}" >&2
    echo -e "${RED}Consider scheduling an update session${NC}" >&2
    
    echo '{"decision": "alert", "severity": "medium", "message": "Multiple major dependency updates available"}'
fi

exit 0
