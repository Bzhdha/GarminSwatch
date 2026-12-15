#!/bin/bash
# Compile le cadran pour un appareil (par défaut : Forerunner 255 Music).
#   scripts/build.sh [fr255m|fr255]
# Variables : SDK_BIN (dossier bin du SDK), DEV_KEY (clé de signature .der)
set -euo pipefail
cd "$(dirname "$0")/.."

DEVICE="${1:-fr255m}"
DEV_KEY="${DEV_KEY:-developer_key.der}"
if [ -z "${SDK_BIN:-}" ]; then
  SDK_BIN=$(find "$HOME/.Garmin/ConnectIQ/Sdks" -maxdepth 3 -name monkeyc -type f 2>/dev/null | sort -V | tail -1 | xargs -r dirname)
fi
[ -x "$SDK_BIN/monkeyc" ] || { echo "SDK Connect IQ introuvable (voir README, Requirements / Prérequis)." >&2; exit 1; }

if [ ! -f "$DEV_KEY" ]; then
  echo "Clé de signature absente : création de $DEV_KEY"
  openssl genrsa -out /tmp/dev_key.pem 4096 2>/dev/null
  openssl pkcs8 -topk8 -inform PEM -outform DER -in /tmp/dev_key.pem -out "$DEV_KEY" -nocrypt
  rm -f /tmp/dev_key.pem
  chmod 600 "$DEV_KEY"
fi

mkdir -p bin
"$SDK_BIN/monkeyc" -d "$DEVICE" -f monkey.jungle -y "$DEV_KEY" -o "bin/GrilleJauges-$DEVICE.prg"
echo "OK : bin/GrilleJauges-$DEVICE.prg"
