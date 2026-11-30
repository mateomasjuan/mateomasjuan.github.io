#!/bin/bash
# Chequeo automático del Despacho: lo corre macOS cada 10 minutos mientras la
# Mac está despierta (y apenas despierta, si se perdió alguno). Si son más de
# las 7 y la edición de hoy todavía no existe, la arma y la publica con diario.sh.
#
# Corre desde una copia del proyecto fuera del Escritorio (~/.despacho-global/repo),
# porque macOS no deja que los procesos de fondo entren al Escritorio.
# El agente que lo dispara está en ~/Library/LaunchAgents/com.mateomasjuan.despacho-global.plist
export PATH="$HOME/.local/bin:/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin"
export GIT_TERMINAL_PROMPT=0
cd "$(dirname "$0")/.." || exit 1

ESTADO="$HOME/.despacho-global"
ULTIMO="$ESTADO/ultimo-intento"
mkdir -p "$ESTADO"

# 1. Solo con la Mac despierta del todo (pantalla encendida), no en los
#    "microdespertares" de mantenimiento con la tapa cerrada.
pmset -g systemstate | grep -q Graphics || exit 0

# 2. Solo desde las 7 de la mañana.
[ "$(date +%H)" -ge 7 ] || exit 0

# 3. Si ya hay un intento hoy en la última hora (o uno en curso), no apilar otro.
if [ -f "$ULTIMO" ] && [ $(( $(date +%s) - $(stat -f %m "$ULTIMO") )) -lt 3600 ]; then
  exit 0
fi

# 4. Traer lo último de GitHub (la edición pudo haberse armado en otro lado).
#    Esta copia es solo para la tarea automática: si quedó trabada (por ejemplo,
#    un choque al subir), se descarta y se alinea con GitHub en vez de rendirse.
if [ -d .git/rebase-merge ] || [ -d .git/rebase-apply ]; then
  echo "=== $(date '+%Y-%m-%d %H:%M') · la copia estaba trabada, la destrabo ==="
  git rebase --abort 2>/dev/null
fi
if ! git pull -q --rebase --autostash origin main 2>/dev/null; then
  git rebase --abort 2>/dev/null
  git fetch -q origin main 2>/dev/null || exit 0   # sin internet: probar en 10 min
  echo "=== $(date '+%Y-%m-%d %H:%M') · no pude traer lo último, me alineo con GitHub ==="
  git reset -q --hard origin/main
fi

# 5. ¿Ya está la edición de hoy?
HOY=$(date +%Y-%m-%d)
FECHA=$(python3 -c "import json; print(json.load(open('despacho-global/data/edicion.json'))['fecha'])" 2>/dev/null)
[ "$FECHA" = "$HOY" ] && exit 0

touch "$ULTIMO"
echo "=== $(date '+%Y-%m-%d %H:%M') · falta la edición de hoy, la armo ==="
bash despacho-global/diario.sh
echo "=== $(date '+%Y-%m-%d %H:%M') · terminó (código $?) ==="
touch "$ULTIMO"
