# Evaluación Parcial N°3 — AUY1102 Ciclo de Vida del Software I
## Aseguramiento de la Calidad del Software con GitHub y GitHub Actions

**Integrantes:** [NOMBRE 1] — [NOMBRE 2]
**Repositorio (público):** https://github.com/crisarmiento65/AUY1102-Pipeline
**Imagen Docker Hub:** `<TU_USUARIO_DOCKERHUB>/auy1102-pipeline`

---

## Resumen del pipeline

El pipeline cubre el ciclo completo **build → test → análisis de calidad y seguridad → publicación**, con *gates* que **interrumpen el despliegue** ante problemas críticos.

```
push a develop  /  PR a main
        │
        ▼
┌─────────────────────────────────────────────────────────────┐
│  ci-cd.yml                                                   │
│  1. Build imagen Docker (stage test) → corre pruebas        │
│     unitarias DENTRO del contenedor      ── GATE 1 (calidad)│
│  2. Build imagen de producción (multi-stage)                │
│  3. Docker Scout → escaneo de CVE        ── GATE 2 (seguridad)│
│  4. Publish a Docker Hub (solo push, solo si 1-3 pasaron)   │
└─────────────────────────────────────────────────────────────┘
        │  (en paralelo, en PR a main)
        ▼
  sonarcloud.yml · snyk.yml · codeql.yml · npm-audit.yml (GHAS)
```

---

## Parte 1 — Automatización con GitHub Actions y Docker

| Requerimiento | Implementación | Archivo |
|---|---|---|
| Fork del repo del docente | Fork de `Fundacion-Instituto-Profesional-Duoc-UC/AUY1102-Pipeline` | repo |
| Dockerfile para dockerizar la app | Dockerfile **multi-stage** (deps → test → build → production), imagen final mínima y usuario no-root | `Dockerfile` |
| Construcción de la imagen Docker | Job `build-test-scan` (stages con `docker/build-push-action`) | `.github/workflows/ci-cd.yml` |
| Pruebas unitarias dentro del contenedor | Stage `test` del Dockerfile (`npm run test:unit`); si falla, la imagen no se construye | `Dockerfile` + `ci-cd.yml` |
| Publicación en Docker Hub si las pruebas pasan | Job `publish` con `needs: build-test-scan` + `if: github.event_name == 'push'` | `ci-cd.yml` |
| Disparo en push a `develop` y PR a `main` | `on: push:[develop,main]` / `pull_request:[main]` | `ci-cd.yml` |

---

## Parte 2 — Análisis de Código y Seguridad

| Requerimiento | Herramienta / workflow | Disparo |
|---|---|---|
| Análisis estático de código (SAST) | **SonarCloud** (`sonarcloud.yml`) | PR a `main` |
| Análisis de dependencias + SAST | **Snyk** (`snyk.yml`: `test` + `code test`) | PR a `main` |
| GitHub Advanced Security: análisis de dependencias | **Dependency Review** + Dependabot (`npm-audit.yml`, `dependabot.yml`) | PR a `main` |
| GitHub Advanced Security: escaneo de secretos | **Secret Scanning** (ajuste del repo) + detecta el token de `credentials.yml` | repo |
| GitHub Advanced Security: SAST | **CodeQL** (`codeql.yml`) | push/PR a `main`, semanal |
| Escaneo de la imagen Docker | **Docker Scout** (`cves`, `only-severity: critical`) | en el pipeline |
| Interrumpir el despliegue ante problemas críticos | **GATE 1** (tests) + **GATE 2** (Scout `exit-code: true`); `publish` depende de ambos | `ci-cd.yml` |

---

## Mapeo a los Indicadores de Evaluación (rúbrica)

### IE4.1.1 — Reconoce componentes de CI/CD (ética e integridad) · 33%
- **CI** (integración continua): build + pruebas automáticas en cada cambio.
- **CD** (entrega/despliegue continuo): publicación automática de la imagen a Docker Hub.
- Componentes: *runners*, *jobs*, *steps*, *secrets*, *triggers*, *artifacts*, imágenes/registros.
- **Integridad y ética:** uso de **secretos** (`DOCKERHUB_TOKEN`, `SONAR_TOKEN`, `SNYK_TOKEN`) en vez de credenciales en el código; *secret scanning* para evitar filtraciones; el pipeline **bloquea** el despliegue de código inseguro (no se publica software vulnerable).

### IE4.2.1 — Diseña pipelines de CI/CD · 33%
- Diseño por **etapas con dependencias** (`needs`) y *gates*: ninguna publicación ocurre sin pasar tests y escaneo.
- Separación **PR a main** (validar/gate, sin publicar) vs **push a develop** (construir y publicar) → estrategia de ramas `develop`/`main`.
- Dockerfile **multi-stage** para separar dependencias, pruebas, compilación y runtime (imagen final pequeña y segura).

### IE4.3.1 — Implementa pipelines de CI/CD · 34%
- Workflows funcionales en `.github/workflows/`: `ci-cd.yml`, `sonarcloud.yml`, `snyk.yml`, `codeql.yml`, `npm-audit.yml`, `test-coverage.yml`.
- Ejecuciones reales en la pestaña **Actions**, imagen publicada en **Docker Hub**, y hallazgos visibles en **SonarCloud**, **Snyk** y la pestaña **Security** (CodeQL / Secret Scanning / Dependabot).

---

## Pasos manuales para dejarlo operativo (checklist)

- [ ] Crear las ramas **`main`** y **`develop`** (y definir `main` como rama por defecto).
- [ ] **Secrets** del repo (Settings → Secrets and variables → Actions):
  - `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN` (token de Docker Hub)
  - `SONAR_TOKEN`, `SNYK_TOKEN`
- [ ] Habilitar GHAS (Settings → Code security and analysis): Dependency graph, Dependabot alerts, **Secret scanning** (y *push protection*).
- [ ] Cambiar visibilidad del repo a **público**.
- [ ] Probar: `git checkout -b develop && git push` → ver corriendo `ci-cd.yml`; abrir un PR `develop → main` → ver Sonar/Snyk/CodeQL/Scout.
- [ ] **Revocar/reemplazar el token de `credentials.yml`** antes de publicar (ver nota de seguridad).
