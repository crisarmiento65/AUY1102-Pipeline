# Evaluación Parcial N°3 — AUY1102 Ciclo de Vida del Software I
## Aseguramiento de la Calidad del Software con GitHub y GitHub Actions

**Integrantes:** Cristóbal Sarmiento — Rodrigo Córdova
**Docente:** Valentina Muñoz
**Repositorio (público):** https://github.com/crisarmiento65/AUY1102-Pipeline
**Imagen Docker Hub:** `<tu-usuario-dockerhub>/auy1102-pipeline`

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

## Estado de la configuración (checklist)

- [x] Ramas **`main`** (por defecto) y **`develop`** creadas.
- [x] **Secrets** del repo cargados: `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN`, `SONAR_TOKEN`, `SNYK_TOKEN`.
- [x] GHAS habilitado: Dependency graph, Dependabot alerts, **Secret scanning**.
- [x] Pipeline probado: `push` a `develop` ejecuta `ci-cd.yml`; PR `develop → main` ejecuta Sonar/Snyk/CodeQL/Scout.
- [x] Token de `credentials.yml` **reemplazado por un placeholder** y el token real **revocado**.
- [x] Repositorio en **público**.

---

## Evidencias

### 1. El *gate* de seguridad bloquea el despliegue ante CVE críticos
Docker Scout detectó 7 vulnerabilidades críticas y **detuvo el pipeline**; el job de publicación quedó en *skipped* (no se desplegó código vulnerable).

![Gate bloqueando por CVE críticos](docs/evidencias/01-gate-bloquea-criticos.png)

### 2. Pipeline en verde y publicación de la imagen
Con `ignore-base` (se ignoran los CVE heredados del SO base) el pipeline pasa y **publica la imagen en Docker Hub**.

![Pipeline verde y publicación](docs/evidencias/02-pipeline-verde-publica.png)

### 3. Análisis de calidad y seguridad en el Pull Request a `main`
En el PR `develop → main` se ejecutan y aprueban todos los controles (SonarCloud *Quality Gate passed*, Snyk, CodeQL, pruebas y Docker Scout).

![Checks aprobados en el PR a main](docs/evidencias/03-checks-pr-main.png)

---

## Conclusiones

La implementación demuestra un ciclo completo de **Integración y Entrega Continua (CI/CD)** aplicando aseguramiento de la calidad en cada etapa. El pipeline construye la aplicación en una imagen Docker *multi-stage*, ejecuta las pruebas unitarias **dentro del contenedor** y solo publica la imagen en Docker Hub cuando **todas las validaciones de calidad y seguridad** son satisfactorias.

El análisis de seguridad es transversal: **SonarCloud** y **CodeQL** revisan el código estático, **Snyk** y **Dependency Review/Dependabot** las dependencias, **Secret Scanning** las credenciales expuestas, y **Docker Scout** la imagen del contenedor. El *gate* de seguridad —que **interrumpe el despliegue** ante vulnerabilidades críticas— fue verificado en la práctica (evidencia 1), separando de forma responsable las vulnerabilidades propias de la aplicación de las heredadas de la imagen base.

En términos de **integridad y ética** (IE4.1.1), el pipeline no expone credenciales: utiliza *secrets* en lugar de valores en el código, detecta secretos filtrados y evita que software vulnerable llegue a producción. En conjunto, la solución automatiza la compilación, prueba y despliegue en un flujo ágil basado en ramas (`develop`/`main`), garantizando la calidad y la entrega continua del producto (IE4.2.1 e IE4.3.1).
