#!/bin/bash
set -e

if [ ! -f "docker-compose.yml" ]; then
    echo "Error: ejecuta este script desde la raíz del proyecto."
    exit 1
fi

echo "Iniciando OpenCode (esto levantará FreeLLMAPI automáticamente)..."
# Quitamos --no-deps para que respete el depends_on
docker compose run --rm opencode