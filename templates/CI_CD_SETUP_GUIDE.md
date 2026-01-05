# CI/CD Enterprise Setup Guide

Guía completa para configurar CI/CD de nivel enterprise en tu proyecto.

## 🚀 Archivos Disponibles en ~/.claude/templates/

### GitHub Actions Workflows

| Archivo | Propósito | Cuándo se ejecuta |
|---------|-----------|-------------------|
| `github/workflows/ci-enterprise.yml` | CI completo - lint, tests, build, security | Push/PR a main/develop |
| `github/workflows/cd-deploy.yml` | Deploy automático con rollback | Push a main o manual |
| `github/workflows/lighthouse-ci.yml` | Performance audits con Lighthouse | PRs a main/develop |
| `github/workflows/release.yml` | Automatización de releases | Tags v*.*.* o manual |

### Configuración de Dependencias

| Archivo | Propósito |
|---------|-----------|
| `github/dependabot.yml` | Auto-updates semanales de dependencias (GitHub nativo) |
| `github/renovate.json` | Alternativa a Dependabot (más potente) |

### Performance & Bundle

| Archivo | Propósito |
|---------|-----------|
| `next.config.bundle-analyzer.js` | Configuración de bundle analyzer |
| `bundle-analyzer-setup.md` | Guía de uso del bundle analyzer |
| `lighthouserc.js` | Configuración de Lighthouse CI |

### Hooks

| Archivo | Propósito |
|---------|-----------|
| `~/.claude/hooks/pre-commit-validation-strict.sh` | Pre-commit estricto con tests, lint, security |
| `~/.claude/hooks/check-outdated.sh` | Alertas de dependencias desactualizadas |

---

## 📦 Setup Rápido (5 minutos)

### 1. Copiar workflows a tu proyecto

```bash
cp ~/.claude/templates/github/workflows/*.yml ./.github/workflows/
cp ~/.claude/templates/github/dependabot.yml ./.github/
cp ~/.claude/templates/lighthouserc.js ./
```

### 2. Configurar secrets en GitHub

Ve a tu repositorio → Settings → Secrets and variables → Actions

**Secrets necesarios:**

| Secret | Descripción | Requerido para |
|--------|-------------|----------------|
| `VERCEL_TOKEN` | Token de Vercel | Deploy workflow |
| `VERCEL_ORG_ID` | Organization ID de Vercel | Deploy workflow |
| `VERCEL_PROJECT_ID` | Project ID de Vercel | Deploy workflow |
| `SLACK_WEBHOOK` | Webhook URL de Slack | Notificaciones |
| `NPM_TOKEN` | Token de npm | Release workflow (si publicas paquete) |

**Cómo obtener tokens:**

```bash
vercel --token=$(vercel login)
vercel env pull

https://api.slack.com/messaging/webhooks
https://www.npmjs.com/settings/YOUR_USERNAME/tokens
```

### 3. Activar workflows

```bash
git add .github/
git commit -m "ci: add enterprise CI/CD workflows"
git push
```

Los workflows se activarán automáticamente en el siguiente push/PR.

---

## 🔧 Configuración Avanzada

### Dependabot vs Renovate

**Dependabot (más simple):**
- Nativo de GitHub
- Configuración YAML
- Buen soporte para npm, GitHub Actions, Docker

```bash
cp ~/.claude/templates/github/dependabot.yml ./.github/
```

**Renovate (más potente):**
- Más opciones de configuración
- Mejor grouping de PRs
- Auto-merge inteligente

```bash
cp ~/.claude/templates/github/renovate.json ./
```

**Recomendación:** Empezá con Dependabot. Migrate a Renovate si necesitás más control.

### Bundle Analyzer

Ver guía completa en: `~/.claude/templates/bundle-analyzer-setup.md`

```bash
pnpm add -D @next/bundle-analyzer
cp ~/.claude/templates/next.config.bundle-analyzer.js ./next.config.js

ANALYZE=true pnpm build
```

### Lighthouse CI

```bash
cp ~/.claude/templates/lighthouserc.js ./

pnpm add -D @lhci/cli
pnpm lhci autorun
```

### Pre-commit Hook Estricto

**Activar en un proyecto:**

```bash
ln -s ~/.claude/hooks/pre-commit-validation-strict.sh ./.git/hooks/pre-commit
chmod +x ./.git/hooks/pre-commit
```

**Desactivar temporalmente:**

```bash
git commit --no-verify -m "message"
```

---

## 🎯 Workflows Explicados

### CI Enterprise (ci-enterprise.yml)

**8 jobs en paralelo:**

1. **Setup** - Detecta package manager
2. **Install** - Instala y cachea deps
3. **Lint** - Biome/ESLint check
4. **TypeCheck** - Verifica tipos
5. **Test** - Unit tests con coverage
6. **Build** - Build de producción
7. **Security** - npm audit + Semgrep
8. **Bundle Analysis** - Análisis de tamaño (solo PRs)

**Optimizaciones:**
- Caché inteligente de deps
- Jobs paralelos
- Detección auto de PM (pnpm/bun/npm)

### CD Deploy (cd-deploy.yml)

**Features:**
- Deploy a Vercel
- Health check automático
- Performance check con Lighthouse
- **Auto-rollback** si falla health check
- Notificaciones Slack

**Environments:**
- `staging` - Deploy manual
- `production` - Auto desde main

### Lighthouse CI (lighthouse-ci.yml)

**Análisis de:**
- Performance score
- Accessibility
- SEO
- Best practices

**Output:**
- Comentario en PR con scores
- Artifacts con reportes HTML

### Release Automation (release.yml)

**Trigger:**
```bash
git tag v1.2.3
git push --tags
```

**Genera:**
- GitHub Release con changelog
- Publica a npm (si no es private)
- Attachments: dist/, build/, .next/

---

## 📊 Métricas y Monitoreo

### Coverage Badges

Agregar a README.md:

```markdown
![Coverage](https://img.shields.io/codecov/c/github/USERNAME/REPO)
```

### Performance Budget

Editar `lighthouserc.js`:

```javascript
'categories:performance': ['error', { minScore: 0.9 }]
```

### Bundle Size Limit

Agregar a `package.json`:

```json
{
  "bundlesize": [
    {
      "path": ".next/static/**/*.js",
      "maxSize": "200 kB"
    }
  ]
}
```

---

## 🚨 Troubleshooting

### "Workflow failed - npm ci"

**Solución:** Lockfile desactualizado

```bash
rm package-lock.json
npm install
git add package-lock.json
git commit -m "chore: update lockfile"
```

### "VERCEL_TOKEN not found"

**Solución:** Configurar secret en GitHub Settings

```bash
vercel whoami
vercel token create
```

### "Tests failed but pass locally"

**Causas comunes:**
- Timezone differences
- Missing env vars
- Race conditions

**Fix:**
```yaml
env:
  TZ: America/Buenos_Aires
  NODE_ENV: test
```

---

## ✅ Checklist de Setup

- [ ] Workflows copiados a `.github/workflows/`
- [ ] Secrets configurados en GitHub
- [ ] Dependabot o Renovate activado
- [ ] Bundle analyzer configurado
- [ ] Lighthouse CI configurado
- [ ] Pre-commit hook activado
- [ ] Primer workflow ejecutado exitosamente
- [ ] Badges agregados al README
- [ ] Equipo notificado del nuevo setup

---

## 📚 Referencias

- [GitHub Actions Docs](https://docs.github.com/en/actions)
- [Vercel CI/CD](https://vercel.com/docs/concepts/git)
- [Lighthouse CI](https://github.com/GoogleChrome/lighthouse-ci)
- [Dependabot](https://docs.github.com/en/code-security/dependabot)
- [Renovate](https://docs.renovatebot.com/)

---

**Configuración Enterprise v2.0.0**  
*Para elevar tu stack a 10/10*
