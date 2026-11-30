#!/bin/bash
# Sube a GitHub la edición del día (solo data/), para que se vea en mateomasjuan.github.io.
# Lo corre la tarea de la mañana después de actualizar.py. También se puede correr a mano:
#   bash publicar.sh
set -euo pipefail
cd "$(dirname "$0")/.."
export GIT_TERMINAL_PROMPT=0   # si falta la clave de GitHub, falla en vez de quedarse esperando

DATA="despacho-global/data"
FECHA=$(python3 -c "import json; print(json.load(open('$DATA/edicion.json'))['fecha'])")

git add "$DATA"
if git diff --cached --quiet -- "$DATA"; then
  echo "Nada nuevo para publicar (la edición $FECHA ya está en GitHub)."
else
  git commit -q -m "Despacho Global: edición del $FECHA" -- "$DATA"
fi

# Si otra corrida subió algo al mismo tiempo y choca, gana la edición recién armada
# (-X theirs, en un rebase, es "lo nuestro"). Si igual falla, deshacer el rebase a medias
# para no dejar la copia trabada.
if ! git pull -q --rebase --autostash -X theirs origin main; then
  git rebase --abort 2>/dev/null || true
  exit 1
fi
git push -q origin main
echo "Edición $FECHA publicada en GitHub. Se ve en la web en 2 o 3 minutos."
