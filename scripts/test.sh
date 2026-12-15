#!/bin/bash
# Compile les tests unitaires (dossier tests/) et les exécute dans le simulateur.
#   scripts/test.sh [fr255m|fr255]
# Variables : SDK_BIN (dossier bin du SDK), DEV_KEY (clé de signature .der)
# Le simulateur est lancé s'il ne tourne pas déjà (en CI : sous Xvfb, voir build.yml).
set -euo pipefail
cd "$(dirname "$0")/.."

DEVICE="${1:-fr255m}"
DEV_KEY="${DEV_KEY:-developer_key.der}"
if [ -z "${SDK_BIN:-}" ]; then
  SDK_BIN=$(find "$HOME/.Garmin/ConnectIQ/Sdks" -maxdepth 3 -name monkeyc -type f 2>/dev/null | sort -V | tail -1 | xargs -r dirname)
fi
[ -x "$SDK_BIN/monkeyc" ] || { echo "SDK Connect IQ introuvable (voir README, Requirements / Prérequis)." >&2; exit 1; }
[ -f "$DEV_KEY" ] || { echo "Clé de signature absente : lancer d'abord scripts/build.sh" >&2; exit 1; }

PRG="bin/Tests-$DEVICE.prg"
mkdir -p bin
"$SDK_BIN/monkeyc" -d "$DEVICE" -f monkey.jungle -y "$DEV_KEY" -o "$PRG" --unit-test

if ! pgrep -x simulator >/dev/null; then
  echo "Démarrage du simulateur…"
  "$SDK_BIN/simulator" > bin/simulateur.log 2>&1 &
  SIM_PID=$!
  trap 'kill $SIM_PID 2>/dev/null || true' EXIT
  sleep 5
fi

# le simulateur met quelques secondes à accepter les connexions : on réessaie
LOG="bin/tests-$DEVICE.log"
for essai in 1 2 3 4 5 6; do
  timeout 300 "$SDK_BIN/monkeydo" "$PRG" "$DEVICE" -t > "$LOG" 2>&1 || true
  grep -qE '(PASSED|FAILED) \(passed=' "$LOG" && break
  echo "Simulateur pas encore prêt (essai $essai)…"
  sleep 5
done
cat "$LOG"

if grep -qE 'PASSED \(passed=' "$LOG"; then
  echo "OK : tous les tests passent sur $DEVICE"
else
  echo "ÉCHEC des tests sur $DEVICE" >&2
  exit 1
fi
