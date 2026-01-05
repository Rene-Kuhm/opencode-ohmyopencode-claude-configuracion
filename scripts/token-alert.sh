#!/bin/bash
# ============================================================================
# Claude Code Token Alert - Verificación independiente de tokens
# Para Plan Max (200K context window)
# ============================================================================

set -euo pipefail

# ============================================================================
# COLORES
# ============================================================================
RESET="\033[0m"
BOLD="\033[1m"
RED="\033[38;2;255;123;114m"
YELLOW="\033[38;2;210;153;34m"
GREEN="\033[38;2;126;231;135m"
ORANGE="\033[38;2;217;119;6m"
FG_DIM="\033[38;2;125;133;144m"

# ============================================================================
# ICONOS
# ============================================================================
ICON_FIRE="󰈸"
ICON_WARN="⚠"
ICON_INFO="󰋼"
ICON_CHECK="✓"
ICON_TOKENS="󱧕"

# ============================================================================
# CONSTANTES
# ============================================================================
MAX_CONTEXT_TOKENS=200000
STATS_FILE="$HOME/.claude.json"

# ============================================================================
# BANNER
# ============================================================================
echo ""
echo -e "${ORANGE}${BOLD}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo -e "${ORANGE}${BOLD}   Claude Code Token Monitor - Plan Max${RESET}"
echo -e "${ORANGE}${BOLD}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo ""

# ============================================================================
# OBTENER ESTADÍSTICAS
# ============================================================================
if [[ ! -f "$STATS_FILE" ]]; then
    echo -e "${RED}${ICON_WARN} Error: No se encontró el archivo de estadísticas${RESET}"
    echo -e "${FG_DIM}Esperado en: $STATS_FILE${RESET}"
    echo ""
    exit 1
fi

# Intentar obtener el proyecto actual
CURRENT_DIR="${CLAUDE_PROJECT_DIR:-$PWD}"

# Leer estadísticas del proyecto
INPUT_TOKENS=$(jq -r --arg dir "$CURRENT_DIR" '.projects[$dir].lastTotalInputTokens // 0' "$STATS_FILE" 2>/dev/null || echo "0")
OUTPUT_TOKENS=$(jq -r --arg dir "$CURRENT_DIR" '.projects[$dir].lastTotalOutputTokens // 0' "$STATS_FILE" 2>/dev/null || echo "0")
CACHE_READ=$(jq -r --arg dir "$CURRENT_DIR" '.projects[$dir].lastTotalCacheReadInputTokens // 0' "$STATS_FILE" 2>/dev/null || echo "0")

# Si no hay stats del proyecto actual, intentar obtener el último proyecto usado
if [[ "$INPUT_TOKENS" == "0" && "$OUTPUT_TOKENS" == "0" ]]; then
    # Obtener el último proyecto con actividad
    LAST_PROJECT=$(jq -r '.projects | to_entries | sort_by(.value.lastUsed // 0) | reverse | .[0].key // ""' "$STATS_FILE" 2>/dev/null || echo "")
    
    if [[ -n "$LAST_PROJECT" ]]; then
        INPUT_TOKENS=$(jq -r --arg dir "$LAST_PROJECT" '.projects[$dir].lastTotalInputTokens // 0' "$STATS_FILE" 2>/dev/null || echo "0")
        OUTPUT_TOKENS=$(jq -r --arg dir "$LAST_PROJECT" '.projects[$dir].lastTotalOutputTokens // 0' "$STATS_FILE" 2>/dev/null || echo "0")
        CACHE_READ=$(jq -r --arg dir "$LAST_PROJECT" '.projects[$dir].lastTotalCacheReadInputTokens // 0' "$STATS_FILE" 2>/dev/null || echo "0")
        CURRENT_DIR="$LAST_PROJECT"
    fi
fi

# Total tokens
TOTAL_TOKENS=$((INPUT_TOKENS + OUTPUT_TOKENS))

# Calcular porcentaje de uso (aproximado)
# Nota: Claude Code internamente calcula esto, nosotros lo estimamos
CONTEXT_USED_PERCENT=$(echo "scale=2; ($TOTAL_TOKENS / $MAX_CONTEXT_TOKENS) * 100" | bc 2>/dev/null || echo "0")
CONTEXT_USED_PERCENT_INT=$(printf "%.0f" "$CONTEXT_USED_PERCENT" 2>/dev/null || echo "0")

TOKENS_REMAINING=$((MAX_CONTEXT_TOKENS - TOTAL_TOKENS))
PERCENT_REMAINING=$((100 - CONTEXT_USED_PERCENT_INT))

# ============================================================================
# FORMATEAR NÚMEROS
# ============================================================================
format_number() {
    local num=$1
    if (( num >= 1000000 )); then
        echo "$(echo "scale=1; $num / 1000000" | bc 2>/dev/null || echo "0")M"
    elif (( num >= 1000 )); then
        echo "$(echo "scale=1; $num / 1000" | bc 2>/dev/null || echo "0")K"
    else
        echo "$num"
    fi
}

INPUT_DISPLAY=$(format_number $INPUT_TOKENS)
OUTPUT_DISPLAY=$(format_number $OUTPUT_TOKENS)
TOTAL_DISPLAY=$(format_number $TOTAL_TOKENS)
REMAINING_DISPLAY=$(format_number $TOKENS_REMAINING)
CACHE_DISPLAY=$(format_number $CACHE_READ)

# ============================================================================
# DETERMINAR ESTADO
# ============================================================================
if (( PERCENT_REMAINING <= 10 )); then
    STATUS_COLOR="$RED"
    STATUS_ICON="$ICON_FIRE"
    STATUS_TEXT="CRÍTICO"
    STATUS_MESSAGE="Iniciá una nueva conversación AHORA"
elif (( PERCENT_REMAINING <= 20 )); then
    STATUS_COLOR="$RED"
    STATUS_ICON="$ICON_WARN"
    STATUS_TEXT="BAJO"
    STATUS_MESSAGE="Considerá iniciar una nueva conversación pronto"
elif (( PERCENT_REMAINING <= 40 )); then
    STATUS_COLOR="$YELLOW"
    STATUS_ICON="$ICON_WARN"
    STATUS_TEXT="PRECAUCIÓN"
    STATUS_MESSAGE="Monitoreá el uso de tokens"
elif (( PERCENT_REMAINING <= 60 )); then
    STATUS_COLOR="$GREEN"
    STATUS_ICON="$ICON_INFO"
    STATUS_TEXT="NORMAL"
    STATUS_MESSAGE="Uso normal de tokens"
else
    STATUS_COLOR="$GREEN"
    STATUS_ICON="$ICON_CHECK"
    STATUS_TEXT="ÓPTIMO"
    STATUS_MESSAGE="Suficientes tokens disponibles"
fi

# ============================================================================
# BARRA DE PROGRESO
# ============================================================================
BARS=40
FILLED=$((CONTEXT_USED_PERCENT_INT * BARS / 100))
EMPTY=$((BARS - FILLED))
BAR="["
for ((i=0; i<FILLED; i++)); do BAR+="█"; done
for ((i=0; i<EMPTY; i++)); do BAR+="░"; done
BAR+="]"

# ============================================================================
# MOSTRAR INFORMACIÓN
# ============================================================================

# Proyecto actual
echo -e "${FG_DIM}Proyecto:${RESET} ${BOLD}$CURRENT_DIR${RESET}"
echo ""

# Estado general
echo -e "${STATUS_COLOR}${BOLD}${STATUS_ICON} ESTADO: $STATUS_TEXT${RESET}"
echo -e "${FG_DIM}$STATUS_MESSAGE${RESET}"
echo ""

# Barra de progreso
echo -e "${BOLD}Context Window Usage:${RESET}"
echo -e "${STATUS_COLOR}$BAR${RESET} ${BOLD}${CONTEXT_USED_PERCENT_INT}%${RESET}"
echo ""

# Detalles de tokens
echo -e "${BOLD}Detalles de Tokens:${RESET}"
echo -e "  ${GREEN}${ICON_TOKENS} Input:${RESET}       $INPUT_DISPLAY tokens"
echo -e "  ${ORANGE}${ICON_TOKENS} Output:${RESET}      $OUTPUT_DISPLAY tokens"
echo -e "  ${FG_DIM}${ICON_TOKENS} Cache Read:${RESET}  $CACHE_DISPLAY tokens"
echo -e "  ${BOLD}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo -e "  ${BOLD}${ICON_TOKENS} Total Usado:${RESET}  $TOTAL_DISPLAY tokens"
echo -e "  ${STATUS_COLOR}${ICON_TOKENS} Restante:${RESET}    ${BOLD}$REMAINING_DISPLAY tokens${RESET} (${BOLD}${PERCENT_REMAINING}%${RESET})"
echo ""

# Límites
echo -e "${FG_DIM}Límite Context Window: 200K tokens (Plan Max)${RESET}"
echo ""

# ============================================================================
# RECOMENDACIONES
# ============================================================================
if (( PERCENT_REMAINING <= 20 )); then
    echo -e "${ORANGE}${BOLD}${ICON_WARN} RECOMENDACIONES:${RESET}"
    echo -e "  ${FG_DIM}1.${RESET} Guardá el trabajo actual"
    echo -e "  ${FG_DIM}2.${RESET} Iniciá una nueva conversación para liberar contexto"
    echo -e "  ${FG_DIM}3.${RESET} Podés referenciar esta conversación en la nueva"
    echo ""
fi

# ============================================================================
# ALERTAS DE TERMINAL
# ============================================================================
if (( PERCENT_REMAINING <= 10 )); then
    echo -e "${RED}${BOLD}╔═══════════════════════════════════════════════════════╗${RESET}"
    echo -e "${RED}${BOLD}║  ${ICON_FIRE}  ALERTA CRÍTICA: TOKENS MUY BAJOS  ${ICON_FIRE}          ║${RESET}"
    echo -e "${RED}${BOLD}╚═══════════════════════════════════════════════════════╝${RESET}"
    echo ""
fi

echo -e "${ORANGE}${BOLD}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo ""
