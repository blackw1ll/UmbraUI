// UmbraUI: the dock (a panel at the bottom screen edge) is translucent as a whole.
// Density: kwinrc [Script-umbraui-dockglass] opacity=0.8 (1 = off)
const OPACITY = Number(readConfig("opacity", 0.8));

function isBottomDock(w) {
    if (!w || !w.dock || !w.output) return false;
    const s = w.output.geometry, g = w.frameGeometry;
    return g.y + g.height / 2 > s.y + s.height / 2;
}

function apply(w) {
    if (isBottomDock(w)) w.opacity = OPACITY;
}

function watch(w) {
    if (!w || !w.dock) return;
    apply(w);
    w.frameGeometryChanged.connect(function () { apply(w); });
}

workspace.windowList().forEach(watch);
workspace.windowAdded.connect(watch);
