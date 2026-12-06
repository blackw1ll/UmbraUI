// UmbraUI panel layout (Plasma 6 desktop scripting). Run by install.sh --layout through
//   qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat umbraui-layout.js)"
// REPLACES all panels on all screens with: a slim top bar + a floating dock at the bottom.
// Desktop wallpapers and desktop widgets are not touched.

panels().forEach(function (p) { p.remove(); });

for (var s = 0; s < screenCount; ++s) {
    // ---- top bar: menu | app menu ...... GPU temp · clock · CPU temp ...... tray · search
    var top = new Panel("org.kde.panel");
    top.screen = s;
    top.location = "top";
    top.height = 28;
    top.lengthMode = "fill";
    top.floating = true;
    top.hiding = "none";
    top.opacity = "translucent";

    var menu = top.addWidget("org.kde.plasma.kickoff");
    menu.currentConfigGroup = ["General"];
    menu.writeConfig("icon", "window-close-symbolic");   // minimal "X" launcher, the author's choice
    top.addWidget("org.kde.plasma.appmenu");
    top.addWidget("org.kde.plasma.panelspacer");
    var gpu = top.addWidget("org.umbraui.temps");
    gpu.currentConfigGroup = ["General"];
    gpu.writeConfig("sensor", "gpu");
    var clock = top.addWidget("org.kde.plasma.digitalclock");
    clock.currentConfigGroup = ["Appearance"];
    clock.writeConfig("showDate", "false");
    clock.writeConfig("showSeconds", "Never");
    var cpu = top.addWidget("org.umbraui.temps");
    cpu.currentConfigGroup = ["General"];
    cpu.writeConfig("sensor", "cpu");
    top.addWidget("org.kde.plasma.panelspacer");
    top.addWidget("org.kde.plasma.systemtray");
    top.addWidget("org.kde.milou");

    // ---- dock: pinned apps + running windows, moves away when a window covers it
    var dock = new Panel("org.kde.panel");
    dock.screen = s;
    dock.location = "bottom";
    dock.height = 70;
    dock.lengthMode = "fit";
    dock.alignment = "center";
    dock.floating = true;
    dock.hiding = "dodgewindows";
    dock.opacity = "translucent";
    var tasks = dock.addWidget("org.kde.plasma.icontasks");
    tasks.currentConfigGroup = ["General"];
    tasks.writeConfig("launchers", [
        "applications:systemsettings.desktop",
        "preferred://filemanager",
        "applications:org.kde.konsole.desktop",
        "preferred://browser"
    ]);
}
