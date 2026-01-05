# Bundle Analyzer Setup

Guía para configurar y usar @next/bundle-analyzer en tu proyecto Next.js.

## Instalación

```bash
pnpm add -D @next/bundle-analyzer

bun add -D @next/bundle-analyzer
```

## Configuración

### Opción 1: Copiar el archivo de configuración completo

```bash
cp ~/.claude/templates/next.config.bundle-analyzer.js ./next.config.js
```

### Opción 2: Agregar manualmente a next.config.js existente

```javascript
const withBundleAnalyzer = require('@next/bundle-analyzer')({
  enabled: process.env.ANALYZE === 'true',
});

module.exports = withBundleAnalyzer({

});
```

## Uso

### Analizar bundle en desarrollo

```bash
ANALYZE=true pnpm dev
ANALYZE=true bun dev
```

### Analizar bundle de producción

```bash
ANALYZE=true pnpm build
ANALYZE=true bun run build
```

Se abrirán automáticamente dos ventanas del navegador:
- **Client bundle** - JavaScript que se envía al cliente
- **Server bundle** - JavaScript que corre en el servidor

## Scripts en package.json

Agregar a tu `package.json`:

```json
{
  "scripts": {
    "analyze": "ANALYZE=true next build",
    "analyze:server": "ANALYZE=true next build && open .next/analyze/server.html",
    "analyze:client": "ANALYZE=true next build && open .next/analyze/client.html"
  }
}
```

Uso:

```bash
pnpm analyze
pnpm analyze:client
pnpm analyze:server
```

## Qué Buscar en el Análisis

### 🔴 Problemas Críticos

- **Bundles > 244 KB**: Exceden el presupuesto de performance
- **Duplicados**: Misma librería incluida múltiples veces
- **Librerías completas**: Cuando solo usás una función (ej: lodash completo)

### ⚠️ Optimizaciones Recomendadas

- **Code splitting**: Dividir en chunks más pequeños
- **Dynamic imports**: Cargar código solo cuando se necesita
- **Tree shaking**: Eliminar código no usado
- **Minimización**: Reducir tamaño de archivos

## Optimizaciones Comunes

### 1. Importar solo lo necesario

```javascript
import { format } from 'date-fns';
```

### 2. Dynamic imports

```javascript
const Chart = dynamic(() => import('./Chart'), {
  loading: () => <Spinner />,
  ssr: false,
});
```

### 3. Lazy loading de rutas

```javascript
const DashboardPage = dynamic(() => import('@/pages/dashboard'));
```

### 4. Optimizar imágenes

```javascript
import Image from 'next/image';

<Image src="/pic.jpg" width={500} height={300} loading="lazy" />
```

## Targets de Bundle Size

| Tipo | Target | Crítico |
|------|--------|---------|
| Initial load | < 200 KB | > 300 KB |
| Total size | < 500 KB | > 1 MB |
| Largest chunk | < 100 KB | > 200 KB |

## CI/CD Integration

El bundle analyzer ya está configurado en el workflow de GitHub Actions (ci-enterprise.yml).

Se ejecuta automáticamente en Pull Requests para detectar incrementos de tamaño.

## Referencias

- [Next.js Bundle Analyzer](https://www.npmjs.com/package/@next/bundle-analyzer)
- [Web.dev - Bundle Size Budget](https://web.dev/your-first-performance-budget/)
- [Next.js Optimization](https://nextjs.org/docs/app/building-your-application/optimizing)
