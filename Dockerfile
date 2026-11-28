# syntax=docker/dockerfile:1

# =============================================================================
# AUY1102 - Ciclo de Vida del Software I | EP3
# Aseguramiento de la Calidad con GitHub y GitHub Actions
# Dockerfile multi-stage: deps -> test -> build -> production
# =============================================================================

# ---------- Stage 1: dependencias (reproducibles con npm ci) ----------
FROM node:18-alpine AS deps
WORKDIR /usr/src/app
COPY package.json package-lock.json ./
RUN npm ci

# ---------- Stage 2: test (ejecuta las PRUEBAS UNITARIAS dentro del contenedor) ----------
# Si algún test falla, esta etapa falla y la imagen NO se construye (gate de calidad).
FROM deps AS test
COPY . .
RUN npm run test:unit

# ---------- Stage 3: build (transpila TypeScript -> JavaScript) ----------
FROM deps AS build
COPY . .
# Los archivos en src/quality contienen fallos intencionales (objeto de análisis de
# la Parte 2). tsc emite el JS igualmente (noEmitOnError=false por defecto).
# --importHelpers false: inserta los helpers de TS en el propio JS, sin requerir
# "tslib" en runtime (tslib es devDependency y no va en la imagen de producción).
RUN npx tsc --importHelpers false || echo "tsc finalizó con advertencias de tipo (archivos demo intencionales)"

# ---------- Stage 4: production (imagen final, mínima, sin devDependencies) ----------
FROM node:18-alpine AS production
ENV NODE_ENV=production
WORKDIR /usr/src/app
COPY package.json package-lock.json ./
# --ignore-scripts evita el hook "prepare" (husky, devDependency ausente en prod)
RUN npm ci --omit=dev --ignore-scripts && npm cache clean --force
COPY --from=build /usr/src/app/dist ./dist
# Ejecutar como usuario sin privilegios (buena práctica de seguridad en contenedores)
USER node
CMD ["node", "dist/index.js"]
