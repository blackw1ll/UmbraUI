# UmbraUI

A dark, quiet theme for **KDE Plasma 6**: graphite surfaces, a muted wine-red accent with a glossy finish,
frosted-glass windows and soft "chocolate" app icons. One script installs and applies everything,
another one undoes it.

[Русская версия](README.ru.md)

![UmbraUI desktop: top bar with temperatures around the clock, floating dock, "Earthset" wallpaper, translucent Konsole](screenshots/desktop.png)

![UmbraUI login screen (SDDM): blurred wallpaper, clock, wine-red password field](screenshots/login.png)

## What you get

| Part | What it does |
|---|---|
| Application style (Kvantum `UmbraUI`) | Translucent, blurred windows (80% dense), dark buttons, glossy wine-red accent |
| Window borders (Aurorae `UmbraUI`) | Calm title bar, rounded corners, no thick frame |
| Colors (`UmbraUI.colors`) | Graphite palette, soft light text, `#8b2e3a` accent |
| Plasma style (`UmbraUI`) | Panels, dock and pop-ups in the same glass tone |
| Icons (`UmbraUI`) | Graphite rounded tiles with muted brand-colored symbols; everything else comes from WhiteSur-dark |
| Sounds (`UmbraUI`) | Soft synthesized "felt" system sounds |
| Splash screen | Blurred wallpaper and a thin progress bar, no logo |
| Glass dock script (KWin) | Makes a bottom panel (dock) translucent as a whole |
| Temperature widget | CPU and GPU chips for the panel; each shows the **hottest** matching sensor right now (all cores, AMD junction/hotspot, several GPUs), colored by thresholds; the tooltip names the sensor |
| Login screen (SDDM, optional) | Matches the desktop; installed separately because it needs `sudo` |

## Requirements

- KDE Plasma **6** (tested on 6.8; Wayland session recommended)
- **Kvantum for Qt6** — draws the translucent windows:

  | Distribution | Command |
  |---|---|
  | Arch, CachyOS, Manjaro, EndeavourOS | `sudo pacman -S kvantum` |
  | Fedora | `sudo dnf install kvantum` |
  | openSUSE | `sudo zypper install kvantum-qt6` |
  | Debian 13, recent Ubuntu | `sudo apt install qt6-style-kvantum` (name may differ on older releases) |

- `curl` and `tar` (to download the WhiteSur icon and cursor themes UmbraUI builds on), or install those yourself and use `--no-deps`

## Install

```bash
git clone https://github.com/blackw1ll/UmbraUI.git
cd UmbraUI
./install.sh --check   # optional: only checks requirements, changes nothing
./install.sh
```

Then **restart open programs** (or log out and back in) so they pick up the new style.

The installer works for your user only and never asks for a password. It runs 9 steps and explains each one;
everything it prints also goes to `~/.local/share/umbraui/install.log`.

| Option | Effect |
|---|---|
| `--check` | Only check requirements |
| `--no-deps` | Do not download WhiteSur icons/cursors (you installed them yourself) |
| `--no-sounds` | Keep your sound theme |
| `--no-splash` | Keep your splash screen |
| `--layout` | Also replace your panels with the UmbraUI layout (otherwise the installer asks) |
| `--no-layout` | Keep your panels, do not ask |

### Login screen (optional)

```bash
sudo ./sddm/install-sddm.sh            # install
sudo ./sddm/install-sddm.sh --remove   # remove
```

Preview it without logging out: `sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/UmbraUI`.

## What exactly the installer changes

Before changing anything it copies your current settings to `~/.local/share/umbraui/backup-<date>/`
(`kdeglobals`, `kwinrc`, `plasmarc`, `ksplashrc`, `kcminputrc`, `Kvantum/kvantum.kvconfig`, GTK `settings.ini`).

**Files it adds**

| Where | What |
|---|---|
| `~/.local/share/aurorae/themes/UmbraUI` | window borders |
| `~/.local/share/plasma/desktoptheme/UmbraUI` | Plasma style |
| `~/.config/Kvantum/UmbraUI` | application style |
| `~/.local/share/color-schemes/UmbraUI.colors` | colors |
| `~/.local/share/icons/UmbraUI` | icons (+ `WhiteSur*`, `WhiteSur-cursors` if they were missing) |
| `~/.local/share/sounds/UmbraUI` | sounds |
| `~/.local/share/plasma/look-and-feel/UmbraUI-splash` | splash screen |
| `~/.local/share/plasma/plasmoids/org.umbraui.temps` | temperature widget |
| `~/.local/share/kwin/scripts/umbraui-dockglass` | glass dock script |

**Settings it sets**: color scheme, Plasma style, icon and cursor themes, widget style `kvantum`,
window decoration `UmbraUI` with border size *None*, blur strength 15 / noise 1, sound theme, splash theme,
glass dock script on (`kwinrc [Script-umbraui-dockglass] opacity=0.8`).
Wallpaper, fonts and shortcuts are **not** touched. Panels are replaced **only if you agree** (or pass `--layout`):
on every screen you get a slim top bar (menu, app menu · GPU temperature, clock, CPU temperature · tray, search)
and a floating dock at the bottom that moves away when a window covers it. Your old panels are saved
(`plasma-org.kde.plasma.desktop-appletsrc`, `plasmashellrc`) and `./uninstall.sh` brings them back.

## Uninstall

```bash
./uninstall.sh          # restore your previous settings and remove UmbraUI files
./uninstall.sh --keep   # restore settings, keep the files (to switch back in System Settings later)
```

It restores the copy made **before the first install**, even if you ran the installer several times.
WhiteSur icons/cursors stay installed (other themes may use them); remove them with
`rm -rf ~/.local/share/icons/WhiteSur*` if you want.

## Known limits and troubleshooting

**Desktop selection rectangle vanishes right after you start dragging** (Dolphin is fine) — a Plasma bug, not
UmbraUI: seen on Plasma 6.8.3 with Qt 6.12.1 on Wayland. In `FolderView.qml` the check
`!mouse.buttons & Qt.LeftButton` cancels the selection when Qt reports no pressed buttons during the drag.
Local workaround (undo it once Plasma is updated with a fix):
```
cp -r /usr/share/plasma/plasmoids/org.kde.desktopcontainment ~/.local/share/plasma/plasmoids/
sed -i 's/if (!mouse.buttons \& Qt.LeftButton) {/if (false) {/' \
  ~/.local/share/plasma/plasmoids/org.kde.desktopcontainment/contents/ui/FolderView.qml
systemctl --user restart plasma-plasmashell
# undo: rm -r ~/.local/share/plasma/plasmoids/org.kde.desktopcontainment && systemctl --user restart plasma-plasmashell
```

**"Kvantum (Qt6) is required"** — install it (see the table above). The Qt5-only package is not enough.

**Programs are not translucent** — restart them; Kvantum is loaded when a program starts. If one program still
ignores it, check it is not forced to another style: `kvantummanager` → *Application Themes*.

**System Settings, System Monitor, Discover stay solid** — this is expected. They are built with QML/Kirigami and
paint their own background, so no Qt style can make them translucent. Colors and borders still match.

**Firefox, Chrome, GTK and Electron apps are not translucent** — also expected: Kvantum styles Qt programs only.
Plasma passes the colors on to GTK apps, so they still look dark.

**The title bar is not blurred** — on purpose. With KWin's blur under the title bar, windows that redraw often
(System Monitor, players) made the title flicker. The title bar is therefore almost solid (97%), and only the
window body is blurred.

**Icons look like Breeze / some are missing** — the WhiteSur-dark base is not installed. Run `./install.sh`
without `--no-deps`, or install [WhiteSur icon theme](https://github.com/vinceliuice/WhiteSur-icon-theme) yourself.

**Download of WhiteSur failed** (no network, proxy, GitHub blocked) — install WhiteSur icons and cursors from their
repositories manually, then `./install.sh --no-deps`.

**Icons did not change until re-login** — your distribution has no `plasma-changeicons` helper in a known place;
the theme is set in the config and applies after logging out and in.

**Can I still resize windows without borders?** — yes, KWin keeps an invisible resize area around each window.

**Two sounds sound like the default ones** — "warning" and "success" are inherited on purpose from KDE's Ocean theme.

**The dock is not translucent** — the script affects a panel at the **bottom** screen edge. Change its density:
`kwriteconfig6 --file kwinrc --group Script-umbraui-dockglass --key opacity 0.7`, then turn the script off and on in
System Settings → Window Management → KWin Scripts.

**X11 session** — should work, but UmbraUI was tested on Wayland only; blur looks best there.

**Something looks broken** — `./uninstall.sh` puts your previous settings back. Please open an issue with
`~/.local/share/umbraui/install.log` attached.

## Tested on

CachyOS (Linux 7.3), KDE Plasma 6.8.3, KDE Frameworks 6.32, Qt 6.12, Kvantum 1.1.9, Wayland;
AMD Ryzen 9 5000-series CPU, NVIDIA RTX 5000-series GPU, 64 GB RAM.

## Credits and license

UmbraUI is made by **blackw1ll** and licensed under **GPL-3.0** (see [LICENSE](LICENSE)).

It is a derivative of the [WhiteSur](https://github.com/vinceliuice) themes by **Vince Liuice** (GPL-3.0):
window borders, Plasma style, Kvantum style and the icon base. The login screen is derived from WhiteSur's SDDM
theme (CC-BY-SA). App symbols in the icons are trademarks of their owners. Details:
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
