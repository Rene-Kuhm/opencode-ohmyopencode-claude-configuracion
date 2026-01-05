#!/bin/bash

set -euo pipefail

# Colors for professional output
GREEN="\033[0;32m"
YELLOW="\033[1;33m"
RED="\033[0;31m"
BLUE="\033[0;34m"
PURPLE="\033[0;35m"
CYAN="\033[0;36m"
BOLD="\033[1m"
NC="\033[0m"

# Installation paths
INSTALL_DIR="$HOME/.claude"
BACKUP_DIR="$HOME/.claude.backups.$(date +%Y%m%d_%H%M%S)"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Professional banner
echo -e "${PURPLE}${BOLD}╔════════════════════════════════════════════════════════════════╗${NC}"
echo -e "${PURPLE}${BOLD}║                     OhMyOpenCode v2.0.0                      ║${NC}"
echo -e "${PURPLE}${BOLD}║               Claude Configuration Installer                 ║${NC}"
echo -e "${PURPLE}${BOLD}║             Enterprise Setup for Solo Development              ║${NC}"
echo -e "${PURPLE}${BOLD}╚════════════════════════════════════════════════════════════════╝${NC}"
echo ""

# Version information
echo -e "${CYAN}📦 Version Information:${NC}"
echo -e "   • Configuration: ${BOLD}v2.0.0${NC}"
echo -e "   • Compatibility: Claude Code Plan Max (2025-2026)"
echo -e "   • Target Platform: macOS / Linux"
echo -e "   • Installation Date: $(date '+%Y-%m-%d %H:%M:%S')"
echo ""

# System requirements check
echo -e "${CYAN}🔍 System Requirements Check:${NC}"

REQUIREMENTS_MET=true

# Node.js check
if command -v node &> /dev/null; then
    NODE_VERSION=$(node --version | cut -d'v' -f2)
    NODE_MAJOR=$(echo "$NODE_VERSION" | cut -d'.' -f1)
    if [[ $NODE_MAJOR -ge 18 ]]; then
        echo -e "   ${GREEN}✓${NC} Node.js v${NODE_VERSION} (compatible)"
    else
        echo -e "   ${RED}✗${NC} Node.js v${NODE_VERSION} (requires v18+)"
        REQUIREMENTS_MET=false
    fi
else
    echo -e "   ${RED}✗${NC} Node.js not found (requires v18+)"
    REQUIREMENTS_MET=false
fi

# Git check
if command -v git &> /dev/null; then
    echo -e "   ${GREEN}✓${NC} Git $(git --version | cut -d' ' -f3) (compatible)"
else
    echo -e "   ${RED}✗${NC} Git not found (required)"
    REQUIREMENTS_MET=false
fi

# OS check
if [[ "$OSTYPE" == "darwin"* ]] || [[ "$OSTYPE" == "linux-gnu"* ]]; then
    echo -e "   ${GREEN}✓${NC} OS: $OSTYPE (compatible)"
else
    echo -e "   ${YELLOW}⚠${NC} OS: $OSTYPE (may have compatibility issues)"
fi

if [[ "$REQUIREMENTS_MET" == "false" ]]; then
    echo ""
    echo -e "${RED}❌ Installation cannot proceed. Please install missing requirements.${NC}"
    echo ""
    echo -e "${YELLOW}Recommendations:${NC}"
    echo -e "   • Node.js: ${CYAN}https://nodejs.org/${NC} or ${CYAN}brew install node${NC}"
    echo -e "   • Git: ${CYAN}https://git-scm.com/${NC} or ${CYAN}brew install git${NC}"
    echo ""
    exit 1
fi

echo ""

# Backup existing configuration
if [[ -d "$INSTALL_DIR" ]]; then
    echo -e "${YELLOW}💾 Creating backup of existing configuration...${NC}"
    cp -r "$INSTALL_DIR" "$BACKUP_DIR"
    echo -e "   ${GREEN}✓${NC} Backup created: ${CYAN}$BACKUP_DIR${NC}"
else
    mkdir -p "$INSTALL_DIR"
    echo -e "   ${GREEN}✓${NC} Directory created: ${CYAN}$INSTALL_DIR${NC}"
fi

echo ""

# Installation process
echo -e "${CYAN}🚀 Installing OhMyOpenCode Configuration...${NC}"

echo -e "   ${YELLOW}→${NC} Copying configuration files..."
# Copy all files excluding .git and install script itself
find "$SCRIPT_DIR" -maxdepth 1 ! -name ".git" ! -name "install.sh" ! -name "." -exec cp -r {} "$INSTALL_DIR/" \;

# Make scripts executable
echo -e "   ${YELLOW}→${NC} Setting executable permissions..."
find "$INSTALL_DIR/scripts" -name "*.sh" -exec chmod +x {} \; 2>/dev/null || true
find "$INSTALL_DIR/hooks" -name "*.sh" -exec chmod +x {} \; 2>/dev/null || true

echo -e "   ${GREEN}✓${NC} Files copied and permissions set"
echo ""

# Verification
echo -e "${CYAN}🔍 Verifying Installation...${NC}"

# Critical files check
CRITICAL_FILES=(
    "$INSTALL_DIR/settings.json"
    "$INSTALL_DIR/scripts/token-alert.sh"
    "$INSTALL_DIR/scripts/dev-health.sh"
    "$INSTALL_DIR/scripts/db-backup.sh"
    "$INSTALL_DIR/hooks/pre-commit-validation.sh"
    "$INSTALL_DIR/docs/TOKEN_MONITORING.md"
)

ALL_FILES_PRESENT=true

for file in "${CRITICAL_FILES[@]}"; do
    if [[ -f "$file" ]]; then
        echo -e "   ${GREEN}✓${NC} $(basename "$file")"
    else
        echo -e "   ${RED}✗${NC} $(basename "$file") - MISSING"
        ALL_FILES_PRESENT=false
    fi
done

if [[ "$ALL_FILES_PRESENT" == "false" ]]; then
    echo ""
    echo -e "${RED}❌ Installation verification failed. Missing critical files.${NC}"
    exit 1
fi

echo ""

# Environment setup
echo -e "${CYAN}⚙️  Environment Setup...${NC}"

# Create .zshrc.local if it doesn't exist
if [[ ! -f "$HOME/.zshrc.local" ]]; then
    touch "$HOME/.zshrc.local"
    echo -e "   ${GREEN}✓${NC} Created ~/.zshrc.local"
fi

echo -e ""
echo -e "${YELLOW}📝 Environment Variables Required:${NC}"
echo -e "   Add the following to ${CYAN}~/.zshrc.local${NC} or ${CYAN}~/.zshrc${NC}:"
echo ""
echo -e "   ${BOLD}# Claude Code MCP Servers${NC}"
echo -e "   export GITHUB_TOKEN=\"ghp_...\"                    # GitHub integration"
echo -e "   export MAGIC_API_KEY=\"...\"                       # 21st.dev UI components"
echo -e "   export NOTION_API_KEY=\"ntn_...\"                  # Documentation sync"
echo -e "   export SENTRY_DSN=\"https://...\"                  # Error tracking"
echo -e "   export BRAVE_API_KEY=\"...\"                       # Premium search"
echo ""

# Next steps
echo -e "${CYAN}🎯 Installation Complete!${NC}"
echo ""
echo -e "${GREEN}✅ Status: Successfully installed OhMyOpenCode v2.0.0${NC}"
echo -e "${GREEN}✅ Location: $INSTALL_DIR${NC}"
echo -e "${GREEN}✅ Backup: $BACKUP_DIR${NC}"
echo ""

echo -e "${YELLOW}🚀 Quick Start Commands:${NC}"
echo ""
echo -e "   ${CYAN}1. Restart your terminal or run:${NC}"
echo -e "      ${PURPLE}source ~/.zshrc${NC}"
echo ""
echo -e "   ${CYAN}2. Configure your API keys:${NC}"
echo -e "      ${PURPLE}nano ~/.zshrc.local${NC}"
echo ""
echo -e "   ${CYAN}3. Verify installation:${NC}"
echo -e "      ${PURPLE}~/.claude/scripts/dev-health.sh${NC}"
echo ""
echo -e "   ${CYAN}4. Check token monitoring:${NC}"
echo -e "      ${PURPLE}~/.claude/scripts/token-alert.sh${NC}"
echo ""

echo -e "${YELLOW}📚 Resources:${NC}"
echo -e "   • Documentation: ${CYAN}$INSTALL_DIR/docs/${NC}"
echo -e "   • Scripts: ${CYAN}$INSTALL_DIR/scripts/${NC}"
echo -e "   • Templates: ${CYAN}$INSTALL_DIR/templates/${NC}"
echo -e "   • Repository: ${CYAN}https://github.com/Rene-Kuhm/opencode-ohmyopencode-claude-configuracion${NC}"
echo ""

echo -e "${GREEN}${BOLD}🎉 OhMyOpenCode v2.0.0 installed successfully!${NC}"
echo -e "${GREEN}${BOLD}   Ready for enterprise-level solo development${NC}"
echo ""