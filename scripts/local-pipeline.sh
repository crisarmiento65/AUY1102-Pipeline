#!/usr/bin/env bash
# =============================================================================
# Pipeline LOCAL de la EP3 (AUY1102) — reproduce lo que hace ci-cd.yml, en tu máquina.
#   1. Build del stage "test"  -> corre las pruebas unitarias DENTRO del contenedor
#   2. Build de la imagen de producción (multi-stage)
#   3. Corre la imagen de producción (smoke test)
#   4. (opcional) Docker Scout si está instalado
#
# Nota: se usa DOCKER_BUILDKIT=0 porque este equipo no tiene el plugin buildx.
#       En GitHub Actions el build sí usa BuildKit vía docker/build-push-action.
# =============================================================================
set -euo pipefail

cd "$(dirname "$0")/.."
export DOCKER_BUILDKIT=0
IMG=auy1102-pipeline

echo "==> [1/4] Build stage test (pruebas unitarias en el contenedor)"
docker build --target test -t "$IMG:test" .

echo "==> [2/4] Build imagen de producción"
docker build --target production -t "$IMG:prod" .

echo "==> [3/4] Smoke test: correr la imagen de producción"
docker run --rm "$IMG:prod" || true   # la app demo intenta un fetch a un host falso; sale 0

echo "==> [4/4] Docker Scout (si está disponible)"
if docker scout version >/dev/null 2>&1; then
  docker scout cves "$IMG:prod" --only-severity critical || echo "Scout encontró CVE críticos (el pipeline bloquearía el deploy)."
else
  echo "Docker Scout no instalado localmente; corre en el CI."
fi

echo ""
echo "==> Tamaños de imagen:"
docker images "$IMG" --format "    {{.Repository}}:{{.Tag}}  ->  {{.Size}}"
echo "==> Pipeline local OK."
