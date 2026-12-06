#!/usr/bin/env bash
# UmbraUI login screen for SDDM (optional). Needs root because SDDM themes live in /usr/share/sddm/themes.
#   sudo ./sddm/install-sddm.sh            install and select the UmbraUI login screen
#   sudo ./sddm/install-sddm.sh --remove   remove it (SDDM falls back to its previous/default theme)
# Changes only: /usr/share/sddm/themes/UmbraUI and /etc/sddm.conf.d/zz-umbraui.conf
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Run with sudo:  sudo $0 ${1:-}"; exit 1; }
DST=/usr/share/sddm/themes/UmbraUI
CONF=/etc/sddm.conf.d/zz-umbraui.conf
if [ "${1:-}" = "--remove" ]; then
  rm -rf "$DST" "$CONF"; echo "Removed. The previous login screen is back after the next logout or reboot."; exit 0
fi
command -v sddm >/dev/null || { echo "SDDM is not installed: your system uses another login manager. Nothing changed."; exit 1; }
SRC="$(cd "$(dirname "$0")/.." && pwd)/themes/sddm/UmbraUI"
[ -d "$SRC" ] || { echo "themes/sddm/UmbraUI not found next to this script."; exit 1; }
rm -rf "$DST"; cp -r "$SRC" "$DST"; chmod -R a+rX "$DST"
mkdir -p /etc/sddm.conf.d
printf '[Theme]\nCurrent=UmbraUI\n' > "$CONF"
echo "Installed. You will see the UmbraUI login screen after the next logout or reboot."
echo "Preview without logging out:  sddm-greeter-qt6 --test-mode --theme $DST"
echo "If the login screen ever looks broken: switch to a text console (Ctrl+Alt+F3), log in, and run"
echo "  sudo rm -rf $DST $CONF   then reboot."
