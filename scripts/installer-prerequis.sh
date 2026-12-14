#!/bin/bash
# Installe et vérifie les prérequis (Ubuntu 24.04 ou plus récent). Relançable sans risque.
#   scripts/installer-prerequis.sh
# 1. paquets système (sudo seulement s'il en manque)
# 2. dernier SDK Connect IQ (téléchargement public, sans compte)
# 3. appareils fr255 / fr255m et leurs polices (SDK Manager, compte Garmin)
# La clé de signature est créée par scripts/build.sh au premier lancement.
set -euo pipefail

CIQ="$HOME/.Garmin/ConnectIQ"
DEVICES="fr255 fr255m"
SDK_URL="https://developer.garmin.com/downloads/connect-iq/sdks"
DL="$(xdg-user-dir DOWNLOAD 2>/dev/null || echo "$HOME/Downloads")"
SM_DIR="${SM_DIR:-$DL/connectiq-sdk-manager-linux}"

ok()     { printf '  ✓ %s\n' "$1"; }
erreur() { printf '  ✗ %s\n' "$1" >&2; exit 1; }

echo "== Paquets système"
PKGS="openssl unzip curl python3 libwebkit2gtk-4.1-0 libjavascriptcoregtk-4.1-0 libsoup-3.0-0 \
      libsecret-1-0 libusb-1.0-0 gvfs-backends libmtp-runtime"
command -v java >/dev/null || PKGS="$PKGS openjdk-21-jre-headless"
MANQUANTS=$(for p in $PKGS; do dpkg -s "$p" >/dev/null 2>&1 || echo "$p"; done)
if [ -n "$MANQUANTS" ]; then
  sudo apt-get update -qq
  sudo apt-get install -y --no-install-recommends $MANQUANTS
fi
ok "paquets présents ; $(java -version 2>&1 | head -1)"

echo "== SDK Connect IQ"
LATEST=$(curl -fsS "$SDK_URL/sdks.json" | python3 -c "import sys,json; print(json.load(sys.stdin)[-1]['linux'])")
SDK_DIR="$CIQ/Sdks/${LATEST%.zip}"
if [ ! -x "$SDK_DIR/bin/monkeyc" ]; then
  mkdir -p "$CIQ/Sdks"
  curl -fL -o "/tmp/$LATEST" "$SDK_URL/$LATEST"
  unzip -q "/tmp/$LATEST" -d "$SDK_DIR"
  rm "/tmp/$LATEST"
  chmod +x "$SDK_DIR"/bin/*
fi
ok "${LATEST%.zip}"
MISSING=$(ldd "$SDK_DIR/bin/simulator" | grep 'not found' || true)
[ -z "$MISSING" ] && ok "le simulateur démarre sur ce système" \
  || printf '  ! simulateur : bibliothèques manquantes\n%s\n' "$MISSING"

echo "== Appareils ($DEVICES)"
manquent() { for d in $DEVICES; do [ -f "$CIQ/Devices/$d/compiler.json" ] || echo "$d"; done; [ -d "$CIQ/Fonts" ] || echo "polices"; }
if [ -n "$(manquent)" ]; then
  [ -x "$SM_DIR/bin/sdkmanager" ] || erreur "SDK Manager absent : le télécharger sur https://developer.garmin.com/connect-iq/sdk/ et le décompresser dans $SM_DIR"
  echo "  Le SDK Manager s'ouvre : se connecter, onglet Devices, télécharger Forerunner 255 et 255 Music, puis le fermer."
  "$SM_DIR/bin/sdkmanager" >/dev/null 2>&1 || true
  [ -z "$(manquent)" ] || erreur "il manque encore : $(manquent | tr '\n' ' ')"
fi
ok "appareils et polices présents"

echo "Terminé. Compiler : scripts/build.sh · Tester : scripts/test.sh · Installer : scripts/install.sh"
