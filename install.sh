#!/usr/bin/env bash
# UmbraUI — dark, quiet, frosted-glass theme for KDE Plasma 6.
# Installs everything for the current user only (no sudo). Login screen: see sddm/install-sddm.sh.
#
#   ./install.sh                 install and apply everything
#   ./install.sh --no-deps       do not download WhiteSur icons/cursors (install them yourself)
#   ./install.sh --no-sounds     keep your current sound theme
#   ./install.sh --no-splash     keep your current splash screen
#   ./install.sh --layout        also replace your panels with the UmbraUI top bar + dock (asked otherwise)
#   ./install.sh --no-layout     keep your panels, do not ask
#   ./install.sh --check         only check requirements, change nothing
#   ./uninstall.sh               undo (restores the settings saved before installing)
#
# Log of every run: ~/.local/share/umbraui/install.log
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
T="$HERE/themes"
DATA="$HOME/.local/share"
STATE="$DATA/umbraui"
LOG="$STATE/install.log"

# Pinned versions of the WhiteSur base (GPL-3.0, by Vince Liuice) that UmbraUI was made and tested with.
ICONS_REPO="vinceliuice/WhiteSur-icon-theme";  ICONS_SHA="73d8040da51a9ed74e47c7366e7e9ff437601a5c"
CURSORS_REPO="vinceliuice/WhiteSur-cursors";   CURSORS_SHA="e190baf618ed95ee217d2fd45589bd309b37672b"

DEPS=1 SOUNDS=1 SPLASH=1 CHECK_ONLY=0 LAYOUT=ask
for a in "$@"; do
  case "$a" in
    --no-deps) DEPS=0 ;; --no-sounds) SOUNDS=0 ;; --no-splash) SPLASH=0 ;; --check) CHECK_ONLY=1 ;; --layout) LAYOUT=yes ;; --no-layout) LAYOUT=no ;;
    -h|--help) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $a (see ./install.sh --help)"; exit 2 ;;
  esac
done

mkdir -p "$STATE"
exec > >(tee -a "$LOG") 2>&1
echo; echo "=== UmbraUI install $(date '+%F %T') ==="

step() { echo; echo "==> $*"; }
ok()   { echo "    ok: $*"; }
warn() { echo "    WARNING: $*"; }
die()  { echo; echo "ERROR: $*"; echo "Nothing after this point was changed. Log: $LOG"; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

# ---------------------------------------------------------------- 1. requirements
step "1/9 Checking requirements"
[ "$(id -u)" -ne 0 ] || die "Do not run as root or with sudo: the theme is installed for your user."
[ -d "$T/aurorae/UmbraUI" ] || die "Run this script from the unpacked UmbraUI folder (themes/ not found next to it)."

PV="$(plasmashell --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+' | head -1 || true)"
[ -n "$PV" ] || die "KDE Plasma not found (plasmashell). UmbraUI is a theme for KDE Plasma 6."
[ "${PV%%.*}" -ge 6 ] || die "Plasma $PV found, Plasma 6 is required."
ok "Plasma $PV"
[ "${XDG_SESSION_TYPE:-}" = "wayland" ] || warn "session is '${XDG_SESSION_TYPE:-unknown}', UmbraUI was tested on Wayland."

QDBUS=""; for q in qdbus6 qdbus-qt6 qdbus; do have "$q" && { QDBUS="$q"; break; }; done
MISSING=()
for c in kwriteconfig6 kreadconfig6 plasma-apply-colorscheme plasma-apply-desktoptheme plasma-apply-cursortheme; do
  have "$c" || MISSING+=("$c")
done
[ -n "$QDBUS" ] || MISSING+=("qdbus6")
[ ${#MISSING[@]} -eq 0 ] || die "Missing commands: ${MISSING[*]}. They come with Plasma 6 (packages plasma-workspace, kconfig, qt6-tools)."
ok "Plasma tools found ($QDBUS)"

# Kvantum draws the translucent windows. Needs the Qt6 version.
KV_STYLE=$(find /usr/lib*/ /usr/lib*/*/ -maxdepth 4 -path '*qt6/plugins/styles/libkvantum.so' 2>/dev/null | head -1 || true)
if ! have kvantummanager || [ -z "$KV_STYLE" ]; then
  echo "    Kvantum for Qt6 is not installed. Install it with your package manager, then run ./install.sh again:"
  echo "      Arch / CachyOS / Manjaro : sudo pacman -S kvantum"
  echo "      Fedora                   : sudo dnf install kvantum"
  echo "      openSUSE                 : sudo zypper install kvantum-qt6"
  echo "      Debian 13 / recent Ubuntu: sudo apt install qt6-style-kvantum   (name may differ on older releases)"
  die "Kvantum (Qt6) is required."
fi
ok "Kvantum (Qt6 style: $KV_STYLE)"

CHANGEICONS=""
for p in /usr/lib/plasma-changeicons /usr/libexec/plasma-changeicons /usr/lib64/libexec/plasma-changeicons \
         /usr/lib/*/libexec/plasma-changeicons /usr/lib/libexec/plasma-changeicons; do
  [ -x "$p" ] && { CHANGEICONS="$p"; break; }
done
[ -n "$CHANGEICONS" ] && ok "icon switcher: $CHANGEICONS" || warn "plasma-changeicons not found: the icon theme will be set in the config only (applies after re-login)."

icon_theme_present() { [ -f "$DATA/icons/$1/index.theme" ] || [ -f "/usr/share/icons/$1/index.theme" ]; }
NEED_DL=0
icon_theme_present WhiteSur-dark   || NEED_DL=1
icon_theme_present WhiteSur-cursors || NEED_DL=1
if [ $NEED_DL = 1 ] && [ $DEPS = 1 ]; then
  have curl || die "curl is needed to download the WhiteSur icons/cursors (or install them yourself and use --no-deps)."
  have tar  || die "tar is needed to unpack the WhiteSur icons/cursors."
fi
[ $NEED_DL = 1 ] && [ $DEPS = 0 ] && warn "WhiteSur icons/cursors are not installed and --no-deps is set: many icons will fall back to Breeze."

[ $CHECK_ONLY = 1 ] && { echo; echo "Check finished: everything needed is in place. Nothing was changed."; exit 0; }

# ---------------------------------------------------------------- 2. backup
step "2/9 Saving your current settings (for ./uninstall.sh)"
B="$STATE/backup-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$B"
for f in kdeglobals kwinrc plasmarc ksplashrc kcminputrc Kvantum/kvantum.kvconfig gtk-3.0/settings.ini gtk-4.0/settings.ini \
         plasma-org.kde.plasma.desktop-appletsrc plasmashellrc; do
  [ -f "$HOME/.config/$f" ] && { mkdir -p "$B/$(dirname "$f")"; cp -a "$HOME/.config/$f" "$B/$f"; }
done
# uninstall.sh restores the copy made BEFORE the first install (a repeated install would only save UmbraUI itself)
if [ -f "$STATE/last-backup" ] && [ -d "$(cat "$STATE/last-backup")" ]; then
  ok "saved to $B; ./uninstall.sh will still restore the pre-UmbraUI copy: $(cat "$STATE/last-backup")"
else
  echo "$B" > "$STATE/last-backup"; ok "saved to $B"
fi

# ---------------------------------------------------------------- 3. WhiteSur base
step "3/9 WhiteSur icons and cursors (base for the UmbraUI icons)"
fetch_install() {  # repo sha what
  local tmp; tmp="$(mktemp -d)"
  echo "    downloading $1 @ ${2:0:7} ..."
  curl -fsSL --retry 3 "https://github.com/$1/archive/$2.tar.gz" | tar -xz -C "$tmp" || { rm -rf "$tmp"; die "download of $1 failed (network?). Retry, or install it yourself and use --no-deps."; }
  ( cd "$tmp"/*/ && ./install.sh >/dev/null ) || { rm -rf "$tmp"; die "the $1 installer failed."; }
  rm -rf "$tmp"; ok "$3 installed into $DATA/icons"
}
if [ $DEPS = 0 ]; then ok "skipped (--no-deps)"
else
  icon_theme_present WhiteSur-dark    && ok "WhiteSur icons already installed"   || fetch_install "$ICONS_REPO"   "$ICONS_SHA"   "WhiteSur icons"
  icon_theme_present WhiteSur-cursors && ok "WhiteSur cursors already installed" || fetch_install "$CURSORS_REPO" "$CURSORS_SHA" "WhiteSur cursors"
fi

# ---------------------------------------------------------------- 4. copy files
step "4/9 Copying theme files"
put() { rm -rf "$2"; mkdir -p "$(dirname "$2")"; cp -r "$1" "$2"; ok "$(basename "$2") -> ${2/#$HOME/\~}"; }
put "$T/aurorae/UmbraUI"                 "$DATA/aurorae/themes/UmbraUI"
put "$T/plasma/UmbraUI"                  "$DATA/plasma/desktoptheme/UmbraUI"
put "$T/kvantum/UmbraUI"                 "$HOME/.config/Kvantum/UmbraUI"
mkdir -p "$DATA/color-schemes"; cp "$T/color-schemes/UmbraUI.colors" "$DATA/color-schemes/"; ok "UmbraUI.colors"
put "$T/icons/UmbraUI"                   "$DATA/icons/UmbraUI"
put "$T/plasmoids/org.umbraui.temps"     "$DATA/plasma/plasmoids/org.umbraui.temps"
put "$T/kwin-scripts/umbraui-dockglass"  "$DATA/kwin/scripts/umbraui-dockglass"
for w in "$T"/wallpapers/*/; do put "$w" "$DATA/wallpapers/$(basename "$w")"; done
[ $SOUNDS = 1 ] && put "$T/sounds/UmbraUI"        "$DATA/sounds/UmbraUI"
[ $SPLASH = 1 ] && put "$T/splash/UmbraUI-splash" "$DATA/plasma/look-and-feel/UmbraUI-splash"
rm -f "$HOME/.cache/icon-cache.kcache"

# ---------------------------------------------------------------- 5. apply look
step "5/9 Applying colors, Plasma style, icons, cursors"
plasma-apply-colorscheme UmbraUI >/dev/null && ok "color scheme" || warn "color scheme not applied (System Settings > Colors > UmbraUI)"
plasma-apply-desktoptheme UmbraUI >/dev/null && ok "Plasma style" || warn "Plasma style not applied (System Settings > Plasma Style > UmbraUI)"
if [ -n "$CHANGEICONS" ]; then "$CHANGEICONS" UmbraUI >/dev/null 2>&1 && ok "icons" || warn "icons not applied"
else kwriteconfig6 --file kdeglobals --group Icons --key Theme UmbraUI; ok "icons (after re-login)"; fi
if icon_theme_present WhiteSur-cursors; then plasma-apply-cursortheme WhiteSur-cursors >/dev/null && ok "cursors" || warn "cursors not applied"; fi

# ---------------------------------------------------------------- 6. app style
step "6/9 Application style: Kvantum UmbraUI (translucent windows)"
kvantummanager --set UmbraUI >/dev/null 2>&1 || { mkdir -p "$HOME/.config/Kvantum"; printf '[General]\ntheme=UmbraUI\n' > "$HOME/.config/Kvantum/kvantum.kvconfig"; }
kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle kvantum
ok "Kvantum theme set; already open programs change after you restart them"

# ---------------------------------------------------------------- 7. window manager
step "7/9 Window borders, blur, sounds, splash"
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library org.kde.kwin.aurorae.v2
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme __aurorae__svg__UmbraUI
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key BorderSize None       # no 3-4 px band around windows
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key BorderSizeAuto false
kwriteconfig6 --file kwinrc --group Plugins --key blurEnabled true
kwriteconfig6 --file kwinrc --group Effect-blur --key BlurStrength 15
kwriteconfig6 --file kwinrc --group Effect-blur --key NoiseStrength 1
kwriteconfig6 --file kwinrc --group Plugins --key umbraui-dockglassEnabled true
[ -n "$(kreadconfig6 --file kwinrc --group Script-umbraui-dockglass --key opacity)" ] || \
  kwriteconfig6 --file kwinrc --group Script-umbraui-dockglass --key opacity 0.8
ok "window borders, blur, translucent dock script"
if [ $SOUNDS = 1 ]; then
  kwriteconfig6 --file kdeglobals --group Sounds --key Theme UmbraUI
  for g in gtk-3.0 gtk-4.0; do
    f="$HOME/.config/$g/settings.ini"; [ -f "$f" ] && sed -i 's/^gtk-sound-theme-name=.*/gtk-sound-theme-name=UmbraUI/' "$f"
  done
  ok "sounds"
fi
[ $SPLASH = 1 ] && { kwriteconfig6 --file ksplashrc --group KSplash --key Theme UmbraUI-splash; ok "splash screen (seen at next login)"; }

# ---------------------------------------------------------------- 8. panels (optional)
step "8/9 Panel layout: slim top bar + floating dock"
if [ "$LAYOUT" = ask ]; then
  if [ -t 0 ]; then
    echo "    This REPLACES all your panels on all screens (your old panels are saved; ./uninstall.sh brings them back)."
    read -r -p "    Replace panels with the UmbraUI layout? [y/N] " ans
    case "$ans" in y|Y|yes|YES) LAYOUT=yes ;; *) LAYOUT=no ;; esac
  else LAYOUT=no; fi
fi
if [ "$LAYOUT" = yes ]; then
  if "$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat "$HERE/layout/umbraui-layout.js")" >/dev/null; then
    touch "$STATE/layout-applied"
    # panels created for screens other than the first appear only after plasmashell restarts
    # through systemd when Plasma runs that way (a shell started from here would inherit this script's environment)
    if systemctl --user is-active --quiet plasma-plasmashell 2>/dev/null; then systemctl --user restart plasma-plasmashell
    else kquitapp6 plasmashell >/dev/null 2>&1 || true; sleep 2; (setsid kstart plasmashell >/dev/null 2>&1 &); fi
    ok "top bar + dock on every screen (desktop shell restarted)"
  else warn "the layout script failed; your panels may be unchanged. ./uninstall.sh restores them if needed."; fi
else ok "panels kept"; fi

# ---------------------------------------------------------------- 9. reload
step "9/9 Reloading the window manager"
"$QDBUS" org.kde.KWin /KWin reconfigure >/dev/null 2>&1 && ok "KWin reloaded" || warn "could not reload KWin: log out and back in"

echo
echo "Done. UmbraUI is installed."
echo "  * Restart open programs (or log out and in) so they pick up the translucent style."
echo "  * Optional login screen (needs sudo):  sudo ./sddm/install-sddm.sh"
echo "  * Wallpapers (public domain): right-click the desktop > Configure Desktop > 'UmbraUI ...'."
echo "  * Optional temperature widget: right-click the panel > Add Widgets > 'UmbraUI Temperature'."
echo "  * Undo everything:  ./uninstall.sh      Log: $LOG"
