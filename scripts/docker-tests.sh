#!/usr/bin/env bash
# Validation ClaireToolKit sous Docker :
#   - construit l'image Linux (Claire + modules + runner)
#   - démarre PostgreSQL et Redis de test
#   - exécute tous les tests (unitaires + intégration)
#
# Usage:
#   ./scripts/docker-tests.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if docker compose version >/dev/null 2>&1; then
	COMPOSE=(docker compose)
elif [ -x "$(command -v docker-compose 2>/dev/null || true)" ]; then
	COMPOSE=(docker-compose)
else
	echo "ERROR: docker compose (ou docker-compose) est requis" >&2
	exit 1
fi

cleanup() {
	"${COMPOSE[@]}" -f docker/docker-compose.yml down -v >/dev/null 2>&1 || true
}
trap cleanup EXIT

"${COMPOSE[@]}" -f docker/docker-compose.yml up --build \
	--abort-on-container-exit \
	--exit-code-from toolkit
