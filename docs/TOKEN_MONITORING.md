# Sistema de Monitoreo de Tokens - Plan Max

**Configuración enterprise para Claude Plan Max con monitoreo en tiempo real.**

---

## 🎯 Objetivo

Monitorear en tiempo real el uso de tokens durante sesiones largas de trabajo, alertando cuando los tokens disponibles se están agotando.

---

## 📊 Tu Plan: Claude Plan Max

### Límites

| Métrica | Valor |
|---------|-------|
| **Context Window** | 200,000 tokens |
| **Uso Diario** | ~2.5M tokens (5x más que Pro) |
| **Reset** | 24 horas después del primer mensaje del día |

### Ventajas sobre Pro

- **5x más uso**: Plan Max tiene 5 veces más capacidad que Plan Pro
- **Sesiones más largas**: Podés trabajar en conversaciones extensas
- **Proyectos complejos**: Ideal para codebases grandes

---

## 🚀 Componentes del Sistema

### 1. Statusline Enhanced (`~/.claude/statusline-enhanced.sh`)

**Ubicación:** Se ejecuta automáticamente en cada interacción

**Muestra en tiempo real:**
```
󰚩 Sonnet | 📁 ~ | 󱧕 37.2K/200K (81% libre) | 󰍛 19% [█░░░░░░░░░] | 󰄘 $0.0234 | 🕐 05:42
```

**Elementos:**
- **Modelo**: Claude Sonnet/Opus/Haiku
- **Git Branch**: Si estás en un repo
- **Directorio**: Path actual (acortado)
- **Tokens**: Usados/Total (% libre)
- **Context %**: Porcentaje con barra visual
- **Costo**: USD de la sesión actual
- **Hora**: Timestamp actual

### 2. Script de Alertas (`~/.claude/scripts/token-alert.sh`)

**Uso manual:**
```bash
~/.claude/scripts/token-alert.sh
```

**Muestra:**
```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
   Claude Code Token Monitor - Plan Max
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Proyecto: /Users/rene

✓ ESTADO: ÓPTIMO
Suficientes tokens disponibles

Context Window Usage:
[████░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░] 11%

Detalles de Tokens:
  󱧕 Input:       15.9K tokens
  󱧕 Output:      6.4K tokens
  󱧕 Cache Read:  456.6K tokens
  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  󱧕 Total Usado:  22.3K tokens
  󱧕 Restante:    177.6K tokens (89%)

Límite Context Window: 200K tokens (Plan Max)
```

---

## 🚦 Estados y Alertas

### Estados Visuales

| Estado | % Libre | Color | Icono | Acción |
|--------|---------|-------|-------|--------|
| **ÓPTIMO** | >60% | 🟢 Verde | ✓ | Continuar normal |
| **NORMAL** | 40-60% | 🟢 Verde | 󱧕 | Continuar normal |
| **PRECAUCIÓN** | 20-40% | 🟡 Amarillo | ⚠ | Monitorear uso |
| **BAJO** | 10-20% | 🔴 Rojo | ⚠ | Considerar nueva conversación |
| **CRÍTICO** | <10% | 🔴 Rojo | 🔥 | **Iniciar nueva conversación AHORA** |

### Alertas Automáticas

#### Alerta BAJO (≤20% libre)

```
⚠ Advertencia: Quedan 20% de tokens (40K)
```

**Acción:** Monitoreá el uso, considerá finalizar pronto.

#### Alerta CRÍTICA (≤10% libre)

```
🔥 ALERTA: Solo queda 10% de tokens (20K) 🔥
Considerá iniciar una nueva conversación pronto.
```

**Acción:** Guardá el trabajo actual, iniciá nueva conversación.

---

## 🛠️ Uso Práctico

### Monitoreo Durante Trabajo

**El statusline se actualiza automáticamente.** Solo prestá atención cuando cambie de color:

- **Verde** → Todo bien, seguí trabajando
- **Amarillo** → Ojo con el uso, no hagas tareas muy largas
- **Rojo** → Preparate para finalizar y continuar en nueva conversación

### Verificar Estado Manualmente

En cualquier momento:

```bash
~/.claude/scripts/token-alert.sh
```

Te muestra:
- Estado actual (ÓPTIMO/NORMAL/PRECAUCIÓN/BAJO/CRÍTICO)
- Tokens usados vs. disponibles
- Barra de progreso visual
- Recomendaciones si es necesario

### Cuando Llegás a CRÍTICO

1. **Guardá todo**: Asegurate que todo tu trabajo esté guardado
2. **Commit si corresponde**: Si estás en git, hacé commit
3. **Nueva conversación**: Iniciá una nueva conversación
4. **Referenciar anterior**: Podés decir "Continuando desde la conversación anterior donde..."

---

## 📐 Cómo Funciona

### Fuentes de Datos

El sistema lee estadísticas de:

```bash
~/.claude.json
```

Claude Code guarda ahí:
- `lastTotalInputTokens`: Tokens de entrada (tus prompts)
- `lastTotalOutputTokens`: Tokens de salida (mis respuestas)
- `lastTotalCacheReadInputTokens`: Tokens de cache (reutilizados)

### Cálculo de Context Window

```
Context Used = Input Tokens + Output Tokens
Context Remaining = 200,000 - Context Used
Percent Remaining = (Context Remaining / 200,000) * 100
```

**Nota:** Claude Code internamente puede calcular el porcentaje de forma ligeramente distinta debido a optimizaciones internas.

### Cache Read

El `Cache Read` muestra tokens **reutilizados** de conversaciones anteriores. Esto es **GRATIS** en términos de context window, porque Claude usa prompt caching para optimizar.

**Ejemplo:**
```
Input:  15.9K  ← Nuevos tokens que escribiste
Output:  6.4K  ← Tokens de mi respuesta
Cache: 456.6K  ← Tokens reutilizados (GRATIS)
━━━━━━━━━━━━━
Total:  22.3K  ← Solo esto cuenta para el context window
```

---

## 🎨 Personalización

### Cambiar Umbrales de Alerta

Editá `~/.claude/statusline-enhanced.sh`:

```bash
# Línea ~109-144: Determinar color y estado según tokens restantes
if (( PERCENT_REMAINING <= 10 )); then
    # CRÍTICO: 10% o menos
    TOKEN_COLOR="$RED"
    TOKEN_ICON="$ICON_FIRE"
elif (( PERCENT_REMAINING <= 20 )); then
    # ADVERTENCIA: 20% o menos
    TOKEN_COLOR="$RED"
    TOKEN_ICON="$ICON_WARN"
elif (( PERCENT_REMAINING <= 40 )); then
    # PRECAUCIÓN: 40% o menos
    TOKEN_COLOR="$YELLOW"
    TOKEN_ICON="$ICON_WARN"
else
    # NORMAL: más de 40%
    TOKEN_COLOR="$GREEN"
    TOKEN_ICON="$ICON_TOKENS"
fi
```

**Ejemplo:** Si querés alertas más tempranas:
- Cambiar `<= 10` a `<= 15` (crítico a 15% en lugar de 10%)
- Cambiar `<= 20` a `<= 30` (advertencia a 30% en lugar de 20%)

### Cambiar Colores

Colores definidos en líneas 49-65:

```bash
# Anthropic Brand
ORANGE="\033[38;2;217;119;6m"

# GitHub Dark palette
GREEN="\033[38;2;126;231;135m"
RED="\033[38;2;255;123;114m"
YELLOW="\033[38;2;210;153;34m"
```

Podés cambiar los códigos RGB según tu preferencia.

### Cambiar Íconos

Íconos definidos en líneas 75-84 (requiere Nerd Font):

```bash
ICON_CLAUDE="󰚩"
ICON_BRANCH=""
ICON_TOKENS="󱧕"
ICON_WARN="⚠"
ICON_FIRE="󰈸"
```

---

## 🐛 Troubleshooting

### Statusline no se muestra

1. **Verificá que el script sea ejecutable:**
   ```bash
   ls -la ~/.claude/statusline-enhanced.sh
   ```
   Debería tener `rwxr-xr-x`. Si no:
   ```bash
   chmod +x ~/.claude/statusline-enhanced.sh
   ```

2. **Verificá que settings.json esté correcto:**
   ```bash
   grep -A 2 "statusLine" ~/.claude/settings.json
   ```
   Debería mostrar:
   ```json
   "statusLine": {
     "type": "command",
     "command": "~/.claude/statusline-enhanced.sh"
   }
   ```

3. **Ejecutá manualmente para ver errores:**
   ```bash
   echo '{"model":{"displayName":"Sonnet"},"gitBranch":"main","cwd":"'$PWD'","costUsd":0.01,"contextWindowPercent":20}' | ~/.claude/statusline-enhanced.sh
   ```

### Los colores no se ven bien

**Problema:** Tu terminal no soporta 24-bit color.

**Solución:**
1. Usá un terminal moderno: iTerm2, Ghostty, Warp, Kitty
2. O cambiá a colores básicos editando el script

### Token count parece incorrecto

**Normal:** El cálculo es una estimación. Claude Code internamente puede calcular diferente debido a:
- Tokenización específica del modelo
- Optimizaciones internas
- Prompt caching

**Referencia:** El porcentaje del statusline es el **valor oficial** de Claude Code.

---

## 📚 Referencias

### Archivos del Sistema

```
~/.claude/statusline-enhanced.sh        # Statusline principal
~/.claude/scripts/token-alert.sh        # Script de alertas
~/.claude/settings.json                 # Configuración
~/.claude.json                          # Estadísticas (auto-generado)
~/.claude/docs/TOKEN_MONITORING.md      # Esta documentación
```

### Backups

Los backups se crean automáticamente en:

```
~/.claude/backups/settings.json.backup.YYYYMMDD_HHMMSS
```

Para restaurar:

```bash
cp ~/.claude/backups/settings.json.backup.20250105_033659 ~/.claude/settings.json
```

### Comandos Útiles

```bash
# Ver estado actual
~/.claude/scripts/token-alert.sh

# Ver últimas estadísticas raw
jq '.projects' ~/.claude.json

# Ver todos los backups
ls -lh ~/.claude/backups/settings.json.backup.*

# Probar statusline manualmente
echo '{"model":{"displayName":"Sonnet"},"gitBranch":"main","cwd":"'$PWD'","costUsd":0.01,"contextWindowPercent":50}' | ~/.claude/statusline-enhanced.sh
```

---

## 🎓 Tips de Uso

### 1. Conversaciones Largas

**Estrategia:** Dividí proyectos grandes en múltiples conversaciones temáticas.

**Ejemplo:**
- Conversación 1: Setup inicial y arquitectura
- Conversación 2: Implementación de features X, Y
- Conversación 3: Testing y refactoring
- Conversación 4: Documentación y deploy

### 2. Uso Eficiente

**Ahorrá tokens:**
- Sé específico en tus preguntas
- No copies código innecesario en prompts
- Usá referencias a archivos en lugar de pegar código
- Pedí solo lo necesario, no "muéstrame todo el código"

### 3. Monitoreo Proactivo

**Revisá el statusline:**
- Antes de empezar una tarea larga
- Después de respuestas muy extensas
- Si notás que la conversación es larga

**Usá el script de alertas:**
- Antes de tareas críticas
- Si el statusline está en amarillo/rojo
- Para verificar si podés continuar o mejor iniciar nueva conversación

---

## 🔄 Actualización y Mantenimiento

### Backup Regular

```bash
# Crear backup manual
~/.claude/scripts/backup.sh
```

### Restaurar Configuración

```bash
# Ver backups disponibles
ls -lh ~/.claude/backups/

# Restaurar último backup
~/.claude/scripts/restore.sh latest

# Restaurar backup específico
~/.claude/scripts/restore.sh 20250105_033659
```

### Validar Configuración

```bash
~/.claude/scripts/validate.sh
```

---

## 📞 Soporte

**Problemas comunes:**
- [GitHub Issues](https://github.com/anthropics/claude-code/issues)
- [Documentación oficial](https://code.claude.com/docs)

**Configuración específica:**
- Este sistema de monitoreo es personalizado para tu Plan Max
- Configuración creada: 2025-01-05
- Archivos modificados: `statusline-enhanced.sh`, `token-alert.sh`, `settings.json`

---

**Sistema de Monitoreo de Tokens v1.0.0**  
**Configurado para:** Claude Plan Max (200K context window)  
**Última actualización:** 2025-01-05 05:42 AM (America/Buenos_Aires)
