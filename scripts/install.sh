#!/bin/bash
# Copie le cadran compilé sur la montre branchée en USB (MTP, monté par GNOME/gvfs).
#   scripts/install.sh [fr255m|fr255]
set -euo pipefail
cd "$(dirname "$0")/.."

DEVICE="${1:-fr255m}"
PRG="bin/GrilleJauges-$DEVICE.prg"
[ -f "$PRG" ] || { echo "$PRG absent : lancer d'abord scripts/build.sh $DEVICE" >&2; exit 1; }

MNT=$(ls -d /run/user/"$(id -u)"/gvfs/mtp:host=091e_* 2>/dev/null | head -1 || true)
[ -n "$MNT" ] || { echo "Montre Garmin non détectée : branche-la et déverrouille-la." >&2; exit 1; }
APPS="$MNT/Internal Storage/GARMIN/Apps"

# MTP ne permet pas toujours d'écraser un fichier : on supprime l'ancien si besoin
gio remove "$APPS/GrilleJauges.prg" 2>/dev/null || true
gio copy "$PRG" "$APPS/GrilleJauges.prg"
echo "Copié dans GARMIN/Apps. Débranche la montre pour qu'elle installe le cadran."
