#!/usr/bin/env bash
set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

INPUT=$(cat)
TOOL_NAME=$(echo "$INPUT" | jq -r '.tool_name // empty')

if [[ "$TOOL_NAME" != "Bash" ]]; then
    exit 0
fi

COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // empty')

if [[ ! "$COMMAND" =~ "git commit" ]]; then
    exit 0
fi

PROJECT_DIR="${CLAUDE_PROJECT_DIR:-$(pwd)}"

echo -e "${BLUE}=== PRE-COMMIT VALIDATION (STRICT MODE) ===${NC}" >&2
ERRORS=0
WARNINGS=0

STAGED_FILES=$(git -C "$PROJECT_DIR" diff --cached --name-only 2>/dev/null || echo "")

if [[ -z "$STAGED_FILES" ]]; then
    echo -e "${RED}✗ No staged files found${NC}" >&2
    exit 0
fi

echo -e "${YELLOW}Staged files:${NC}" >&2
echo "$STAGED_FILES" | sed 's/^/  /' >&2

if [[ -f "$PROJECT_DIR/package.json" ]]; then
    HAS_LINT=$(jq -r '.scripts.lint // empty' "$PROJECT_DIR/package.json")
    HAS_TYPECHECK=$(jq -r '.scripts.typecheck // empty' "$PROJECT_DIR/package.json")
    HAS_TEST=$(jq -r '.scripts.test // empty' "$PROJECT_DIR/package.json")

    if [[ -f "$PROJECT_DIR/pnpm-lock.yaml" ]]; then
        PM="pnpm"
    elif [[ -f "$PROJECT_DIR/bun.lockb" ]]; then
        PM="bun"
    else
        PM="npm"
    fi

    echo -e "\n${BLUE}1. TypeScript Validation${NC}" >&2
    if [[ -n "$HAS_TYPECHECK" ]]; then
        if ! $PM run typecheck 2>&1 | tail -10 >&2; then
            echo -e "${RED}✗ TypeScript errors found${NC}" >&2
            ERRORS=$((ERRORS + 1))
        else
            echo -e "${GREEN}✓ TypeScript OK${NC}" >&2
        fi
    else
        echo -e "${YELLOW}⊘ TypeScript check skipped (no typecheck script)${NC}" >&2
    fi

    echo -e "\n${BLUE}2. Linter Validation${NC}" >&2
    if [[ -n "$HAS_LINT" ]]; then
        if ! $PM run lint 2>&1 | tail -10 >&2; then
            echo -e "${RED}✗ Lint errors found${NC}" >&2
            ERRORS=$((ERRORS + 1))
        else
            echo -e "${GREEN}✓ Lint OK${NC}" >&2
        fi
    else
        echo -e "${YELLOW}⊘ Lint check skipped (no lint script)${NC}" >&2
    fi

    echo -e "\n${BLUE}3. Unit Tests${NC}" >&2
    if [[ -n "$HAS_TEST" ]]; then
        TS_FILES=$(echo "$STAGED_FILES" | grep -E '\.(ts|tsx|js|jsx)$' || echo "")
        if [[ -n "$TS_FILES" ]]; then
            echo -e "${YELLOW}Running tests for changed files...${NC}" >&2
            if ! $PM test 2>&1 | tail -15 >&2; then
                echo -e "${RED}✗ Tests failed${NC}" >&2
                ERRORS=$((ERRORS + 1))
            else
                echo -e "${GREEN}✓ Tests passed${NC}" >&2
            fi
        else
            echo -e "${YELLOW}⊘ No code files changed, skipping tests${NC}" >&2
        fi
    else
        echo -e "${YELLOW}⊘ Tests skipped (no test script)${NC}" >&2
    fi

    echo -e "\n${BLUE}4. Security Scan${NC}" >&2
    if command -v semgrep &> /dev/null; then
        SEMGREP_PATTERNS=$(echo "$STAGED_FILES" | grep -E '\.(ts|tsx|js|jsx|py|go|java)$' || echo "")
        if [[ -n "$SEMGREP_PATTERNS" ]]; then
            echo -e "${YELLOW}Running Semgrep security scan...${NC}" >&2
            if ! semgrep --config=auto --quiet $SEMGREP_PATTERNS 2>&1 | tail -10 >&2; then
                echo -e "${YELLOW}⚠ Security issues found (warnings only)${NC}" >&2
                WARNINGS=$((WARNINGS + 1))
            else
                echo -e "${GREEN}✓ No security issues${NC}" >&2
            fi
        fi
    else
        echo -e "${YELLOW}⊘ Semgrep not installed, skipping security scan${NC}" >&2
    fi
fi

echo -e "\n${BLUE}5. Sensitive Files Check${NC}" >&2
SENSITIVE_FOUND=0

if echo "$STAGED_FILES" | grep -qE '^\.env$|^\.env\.'; then
    echo -e "${RED}✗ .env file staged${NC}" >&2
    ERRORS=$((ERRORS + 1))
    SENSITIVE_FOUND=1
fi

if echo "$STAGED_FILES" | grep -qE '\.pem$|\.key$|\.p12$|\.pfx$|id_rsa|id_ecdsa'; then
    echo -e "${RED}✗ Private key/certificate file staged${NC}" >&2
    ERRORS=$((ERRORS + 1))
    SENSITIVE_FOUND=1
fi

if echo "$STAGED_FILES" | grep -qiE 'credentials|secrets?\.json|\.aws/credentials'; then
    echo -e "${RED}✗ Credentials file staged${NC}" >&2
    ERRORS=$((ERRORS + 1))
    SENSITIVE_FOUND=1
fi

if [[ $SENSITIVE_FOUND -eq 0 ]]; then
    echo -e "${GREEN}✓ No sensitive files${NC}" >&2
fi

echo -e "\n${BLUE}6. Commit Message Validation${NC}" >&2
MESSAGE=$(echo "$COMMAND" | grep -oP '(?<=-m ")[^"]*' || echo "")

if [[ -n "$MESSAGE" ]]; then
    if [[ "$MESSAGE" =~ ^(feat|fix|docs|style|refactor|perf|test|chore|ci|build|revert)(\(.+\))?: ]]; then
        echo -e "${GREEN}✓ Commit message follows conventional commits${NC}" >&2
    else
        echo -e "${YELLOW}⚠ Commit message doesn't follow conventional commits format${NC}" >&2
        echo -e "${YELLOW}  Expected: type(scope): description${NC}" >&2
        echo -e "${YELLOW}  Examples: feat(auth): add login, fix(api): resolve timeout${NC}" >&2
        WARNINGS=$((WARNINGS + 1))
    fi
else
    echo -e "${YELLOW}⊘ Cannot extract commit message for validation${NC}" >&2
fi

echo -e "\n${BLUE}7. Large Files Check${NC}" >&2
LARGE_FILES_FOUND=0
while IFS= read -r file; do
    if [[ -n "$file" && -f "$PROJECT_DIR/$file" ]]; then
        SIZE=$(wc -c < "$PROJECT_DIR/$file" 2>/dev/null || echo "0")
        if [[ $SIZE -gt 5242880 ]]; then
            SIZE_MB=$((SIZE / 1048576))
            echo -e "${RED}✗ Large file staged (${SIZE_MB}MB): $file${NC}" >&2
            ERRORS=$((ERRORS + 1))
            LARGE_FILES_FOUND=1
        elif [[ $SIZE -gt 1048576 ]]; then
            SIZE_MB=$((SIZE / 1048576))
            echo -e "${YELLOW}⚠ File >1MB: $file (${SIZE_MB}MB)${NC}" >&2
            WARNINGS=$((WARNINGS + 1))
        fi
    fi
done <<< "$STAGED_FILES"

if [[ $LARGE_FILES_FOUND -eq 0 ]]; then
    echo -e "${GREEN}✓ No large files (>5MB)${NC}" >&2
fi

echo -e "\n${BLUE}8. Banned Patterns Check${NC}" >&2
BANNED_FOUND=0

CODE_FILES=$(echo "$STAGED_FILES" | grep -E '\.(ts|tsx|js|jsx)$' || echo "")
if [[ -n "$CODE_FILES" ]]; then
    while IFS= read -r file; do
        if [[ -f "$PROJECT_DIR/$file" ]]; then
            if grep -qE 'console\.(log|debug|info)' "$PROJECT_DIR/$file"; then
                echo -e "${YELLOW}⚠ console.log found in: $file${NC}" >&2
                WARNINGS=$((WARNINGS + 1))
                BANNED_FOUND=1
            fi
            
            if grep -qE 'debugger;' "$PROJECT_DIR/$file"; then
                echo -e "${RED}✗ debugger statement found in: $file${NC}" >&2
                ERRORS=$((ERRORS + 1))
                BANNED_FOUND=1
            fi
            
            if grep -qE '// TODO|// FIXME' "$PROJECT_DIR/$file"; then
                echo -e "${YELLOW}⚠ TODO/FIXME comments found in: $file${NC}" >&2
                WARNINGS=$((WARNINGS + 1))
            fi
        fi
    done <<< "$CODE_FILES"
fi

if [[ $BANNED_FOUND -eq 0 ]]; then
    echo -e "${GREEN}✓ No banned patterns${NC}" >&2
fi

echo -e "\n${BLUE}=== SUMMARY ===${NC}" >&2
echo -e "Errors: ${RED}$ERRORS${NC} | Warnings: ${YELLOW}$WARNINGS${NC}" >&2

if [[ $ERRORS -gt 0 ]]; then
    echo -e "\n${RED}❌ PRE-COMMIT VALIDATION FAILED${NC}" >&2
    echo -e "${RED}Fix $ERRORS error(s) before committing${NC}" >&2
    echo '{"decision": "block", "reason": "Pre-commit validation failed. Fix errors above."}'
    exit 2
fi

if [[ $WARNINGS -gt 0 ]]; then
    echo -e "\n${YELLOW}⚠ $WARNINGS warning(s) found (not blocking)${NC}" >&2
fi

echo -e "\n${GREEN}✅ PRE-COMMIT VALIDATION PASSED${NC}" >&2
exit 0
