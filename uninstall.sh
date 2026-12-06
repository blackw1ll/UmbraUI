#!/usr/bin/env bash
# UmbraUI uninstaller: restores the settings saved by install.sh and removes the UmbraUI files.
#   ./uninstall.sh            restore settings + remove UmbraUI files
#   ./uninstall.sh --keep     restore settings only, keep the files (to switch back later in System Settings)
# The WhiteSur icons/cursors that install.sh may have downloaded are NOT removed (other themes may use them);
# to remove them: rm -rf ~/.local/share/icons/WhiteSur* ~/.local/share/icons/WhiteSur-cursors
# The login screen is removed separately: sudo ./sddm/install-sddm.sh --remove
set -euo pipefail
DATA="$HOME/.local/share"; STATE="$DATA/umbraui"
KEEP=0; [ "${1:-}" = "--keep" ] && KEEP=1
[ "$(id -u)" -ne 0 ] || { echo "Do not run as root."; exit 1; }
QDBUS=""; for q in qdbus6 qdbus-qt6 qdbus; do command -v "$q" >/dev/null && { QDBUS="$q"; break; }; done

B="$(cat "$STATE/last-backup" 2>/dev/null || true)"
if [ -n "$B" ] && [ -d "$B" ]; then
  echo "==> Restoring settings from $B"
  # panels live in plasmashell's memory: stop it, put the old panel files back, start it again
  PANELS=0; [ -f "$STATE/layout-applied" ] && [ -f "$B/plasma-org.kde.plasma.desktop-appletsrc" ] && PANELS=1
  # restart through systemd when Plasma runs that way: a plasmashell started from this script would inherit the
  # script's environment (e.g. $SHELL) and pass it on to every app launched from the panel
  SYSD=0; systemctl --user is-active --quiet plasma-plasmashell 2>/dev/null && SYSD=1
  if [ $PANELS = 1 ]; then
    if [ $SYSD = 1 ]; then systemctl --user stop plasma-plasmashell; else kquitapp6 plasmashell >/dev/null 2>&1 || true; fi
    sleep 2
  fi
  (cd "$B" && find . -type f) | while read -r f; do
    case "$f" in *appletsrc|*plasmashellrc) [ $PANELS = 1 ] || continue ;; esac
    cp -a "$B/$f" "$HOME/.config/$f"; echo "    $f"
  done
  if [ $PANELS = 1 ]; then
    if [ $SYSD = 1 ]; then systemctl --user start plasma-plasmashell
    else (setsid kstart plasmashell >/dev/null 2>&1 || setsid plasmashell >/dev/null 2>&1 &); fi
    rm -f "$STATE/layout-applied"; echo "    panels restored"
  fi
  # re-apply what lives outside config files
  scheme=$(kreadconfig6 --group General --key ColorScheme); [ -n "$scheme" ] && plasma-apply-colorscheme "$scheme" >/dev/null 2>&1 || true
  ptheme=$(kreadconfig6 --file plasmarc --group Theme --key name); plasma-apply-desktoptheme "${ptheme:-default}" >/dev/null 2>&1 || true
  cursor=$(kreadconfig6 --file kcminputrc --group Mouse --key cursorTheme); [ -n "$cursor" ] && plasma-apply-cursortheme "$cursor" >/dev/null 2>&1 || true
  icons=$(kreadconfig6 --group Icons --key Theme)
  for p in /usr/lib/plasma-changeicons /usr/libexec/plasma-changeicons /usr/lib64/libexec/plasma-changeicons /usr/lib/*/libexec/plasma-changeicons; do
    [ -x "$p" ] && { "$p" "${icons:-breeze}" >/dev/null 2>&1 || true; break; }
  done
else
  echo "==> No saved settings found: switching to Breeze defaults"
  kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library org.kde.breeze
  kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme Breeze
  kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key BorderSize Normal
  kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Breeze
  kwriteconfig6 --file ksplashrc --group KSplash --key Theme org.kde.breeze.desktop
  kwriteconfig6 --file kdeglobals --group Sounds --key Theme ocean
  plasma-apply-colorscheme BreezeDark >/dev/null 2>&1 || true
  plasma-apply-desktoptheme default >/dev/null 2>&1 || true
fi
kwriteconfig6 --file kwinrc --group Plugins --key umbraui-dockglassEnabled false

if [ $KEEP = 0 ]; then
  echo "==> Removing UmbraUI files"
  rm -rf "$DATA/aurorae/themes/UmbraUI" "$DATA/plasma/desktoptheme/UmbraUI" "$HOME/.config/Kvantum/UmbraUI" \
         "$DATA/color-schemes/UmbraUI.colors" "$DATA/icons/UmbraUI" "$DATA/sounds/UmbraUI" \
         "$DATA/plasma/look-and-feel/UmbraUI-splash" "$DATA/plasma/plasmoids/org.umbraui.temps" \
         "$DATA/kwin/scripts/umbraui-dockglass" "$DATA"/wallpapers/UmbraUI-*
  rm -f "$HOME/.cache/icon-cache.kcache"
fi
[ -n "$QDBUS" ] && "$QDBUS" org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
echo "Done. Restart open programs or log out and in to see the previous look everywhere."
echo "Backups stay in $STATE (delete the folder if you do not need them)."
