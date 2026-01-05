# Testing E2E con Playwright - Guía Rápida

**Template enterprise para testing end-to-end.**

---

## 🚀 Setup Rápido

### 1. Instalar Playwright

```bash
bun add -D @playwright/test
bunx playwright install
```

### 2. Copiar Template

```bash
cp ~/.claude/templates/testing/playwright.config.ts ./
cp ~/.claude/templates/testing/example.e2e.ts ./e2e/
```

### 3. Ejecutar Tests

```bash
# Todos los tests
bun test:e2e

# Modo watch
bun test:e2e --ui

# Solo un browser
bun test:e2e --project=chromium

# Con reporte
bun test:e2e --reporter=html
```

---

## 📂 Estructura Recomendada

```
project/
├── e2e/
│   ├── home.e2e.ts              # Tests de homepage
│   ├── auth.e2e.ts              # Tests de autenticación
│   ├── products.e2e.ts          # Tests de productos
│   └── utils/
│       ├── fixtures.ts          # Fixtures personalizados
│       └── helpers.ts           # Helpers reutilizables
├── playwright.config.ts         # Configuración
└── package.json
```

---

## 🎯 Patrones de Testing

### 1. Page Object Model (POM)

**Recomendado para apps medianas/grandes.**

```typescript
// e2e/pages/LoginPage.ts
import { type Page, type Locator } from '@playwright/test'

export class LoginPage {
  readonly page: Page
  readonly emailInput: Locator
  readonly passwordInput: Locator
  readonly submitButton: Locator
  readonly errorMessage: Locator

  constructor(page: Page) {
    this.page = page
    this.emailInput = page.getByLabel('Email')
    this.passwordInput = page.getByLabel('Password')
    this.submitButton = page.getByRole('button', { name: 'Log in' })
    this.errorMessage = page.locator('[role="alert"]')
  }

  async goto() {
    await this.page.goto('/login')
  }

  async login(email: string, password: string) {
    await this.emailInput.fill(email)
    await this.passwordInput.fill(password)
    await this.submitButton.click()
  }

  async expectError(message: string) {
    await expect(this.errorMessage).toContainText(message)
  }
}

// e2e/auth.e2e.ts
import { test, expect } from '@playwright/test'
import { LoginPage } from './pages/LoginPage'

test('login with invalid credentials', async ({ page }) => {
  const loginPage = new LoginPage(page)
  
  await loginPage.goto()
  await loginPage.login('invalid@example.com', 'wrong')
  await loginPage.expectError('Invalid credentials')
})
```

### 2. Fixtures Personalizados

**Para compartir setup entre tests.**

```typescript
// e2e/utils/fixtures.ts
import { test as base } from '@playwright/test'
import { LoginPage } from '../pages/LoginPage'

type MyFixtures = {
  loginPage: LoginPage
  authenticatedPage: Page
}

export const test = base.extend<MyFixtures>({
  loginPage: async ({ page }, use) => {
    const loginPage = new LoginPage(page)
    await use(loginPage)
  },

  authenticatedPage: async ({ page }, use) => {
    await page.goto('/login')
    await page.fill('[name="email"]', 'test@example.com')
    await page.fill('[name="password"]', 'password')
    await page.click('button[type="submit"]')
    await page.waitForURL('/dashboard')
    await use(page)
  },
})

export { expect } from '@playwright/test'

// Usar en tests
import { test, expect } from './utils/fixtures'

test('dashboard should be visible', async ({ authenticatedPage }) => {
  await expect(authenticatedPage.locator('h1')).toContainText('Dashboard')
})
```

### 3. Visual Regression Testing

```typescript
test('homepage should match snapshot', async ({ page }) => {
  await page.goto('/')
  
  await expect(page).toHaveScreenshot('homepage.png', {
    fullPage: true,
    maxDiffPixels: 100,
  })
})
```

---

## 🎨 Selectores Recomendados

### Prioridad de Selectores (mejor → peor)

1. **Role-based** (mejor para accesibilidad)
   ```typescript
   page.getByRole('button', { name: 'Submit' })
   page.getByRole('heading', { level: 1 })
   ```

2. **Label-based**
   ```typescript
   page.getByLabel('Email address')
   page.getByPlaceholder('Enter your email')
   ```

3. **Text-based**
   ```typescript
   page.getByText('Welcome back')
   ```

4. **Test ID** (cuando no hay mejor opción)
   ```typescript
   page.getByTestId('user-profile')
   ```

5. **CSS/XPath** (último recurso)
   ```typescript
   page.locator('.btn-primary')
   page.locator('//button[@type="submit"]')
   ```

---

## 🚦 Buenas Prácticas

### ✅ DO

```typescript
await expect(page.getByRole('button')).toBeVisible()
await page.getByRole('button').click()

const count = await page.getByRole('listitem').count()
expect(count).toBeGreaterThan(0)

await page.waitForURL('/dashboard')
await page.waitForLoadState('networkidle')
```

### ❌ DON'T

```typescript
await page.waitForTimeout(5000)

const button = await page.$('.button')
await button.click()

await page.click('#submit')
```

---

## 🔧 Comandos Útiles

```bash
# Ejecutar tests
bun test:e2e

# Modo UI (debug visual)
bun test:e2e --ui

# Solo tests que matchean patrón
bun test:e2e auth

# Modo debug paso a paso
bunx playwright test --debug

# Generar tests automáticamente
bunx playwright codegen http://localhost:3000

# Ver reporte HTML
bunx playwright show-report

# Limpiar cache
rm -rf test-results playwright-report
```

---

## 📊 CI/CD Integration

### GitHub Actions

```yaml
# .github/workflows/e2e.yml
name: E2E Tests

on:
  push:
    branches: [main]
  pull_request:

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      
      - uses: oven-sh/setup-bun@v1
      
      - run: bun install
      
      - run: bunx playwright install --with-deps
      
      - run: bun test:e2e
      
      - uses: actions/upload-artifact@v4
        if: always()
        with:
          name: playwright-report
          path: playwright-report/
          retention-days: 30
```

---

## 🐛 Debugging

### 1. Modo UI

```bash
bunx playwright test --ui
```

### 2. Modo Debug

```bash
bunx playwright test --debug
```

### 3. Traces

```typescript
await page.pause()

await context.tracing.start({ screenshots: true, snapshots: true })
await context.tracing.stop({ path: 'trace.zip' })
```

Abrir trace:
```bash
bunx playwright show-trace trace.zip
```

---

## 📚 Recursos

- [Playwright Docs](https://playwright.dev)
- [Best Practices](https://playwright.dev/docs/best-practices)
- [API Reference](https://playwright.dev/docs/api/class-playwright)

---

**Testing Template v1.0.0**  
**Creado:** 2025-01-05
