import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami
import org.kde.ksysguard.sensors as Sensors

// One temperature chip. Shows the HOTTEST matching sensor right now, so it works on any machine:
// CPU — max over cores + lm_sensors k10temp/zenpower/coretemp (AMD Tctl/Tccd, Intel package/cores);
// GPU — every GPU + lm_sensors amdgpu (edge, junction = hotspot, memory), i915/xe, nouveau.
PlasmoidItem {
    id: root
    preferredRepresentation: compactRepresentation
    readonly property bool gpu: Plasmoid.configuration.sensor === "gpu"
    readonly property var patterns: gpu
        ? [/^gpu\/gpu\d+\/temperature$/, /^lmsensors\/(amdgpu|nouveau|i915|xe)[^\/]*\/temp\d+$/]
        : [/^cpu\/all\/maximumTemperature$/, /^lmsensors\/(k10temp|zenpower|coretemp)[^\/]*\/temp\d+$/]

    property var sensorIds: []
    property real hottest: NaN
    property string hottestId: ""

    function heat(t) {
        if (isNaN(t)) return Kirigami.Theme.textColor
        if (t < 50) return Kirigami.Theme.textColor
        if (t < 70) return "#e5c07b"
        if (t < 85) return "#f0883e"
        return "#ff5555"
    }

    // ---- find matching sensors: walk the sensor tree (it fills asynchronously)
    Sensors.SensorTreeModel {
        id: tree
        onRowsInserted: scan.restart()
        onModelReset: scan.restart()
    }
    Timer { id: scan; interval: 500; onTriggered: root.collect() }
    function collect() {
        const found = []
        const walk = function (parent) {
            for (let r = 0; r < tree.rowCount(parent); ++r) {
                const idx = tree.index(r, 0, parent)
                const id = tree.data(idx, Sensors.SensorTreeModel.SensorId)
                if (id && patterns.some(function (p) { return p.test(id) })) found.push(id)
                walk(idx)
            }
        }
        walk(tree.index(-1, -1))
        found.sort()
        if (JSON.stringify(found) !== JSON.stringify(sensorIds)) sensorIds = found
    }

    // ---- one live sensor per id; the chip shows the max
    Instantiator {
        id: live
        model: root.sensorIds
        delegate: Sensors.Sensor { sensorId: modelData; updateRateLimit: 2000 }
    }
    Timer {
        interval: 2000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            let best = NaN, bestId = ""
            for (let i = 0; i < live.count; ++i) {
                const s = live.objectAt(i)
                const v = (s && s.value !== undefined) ? Number(s.value) : NaN
                if (!isNaN(v) && v > 0 && v < 150 && (isNaN(best) || v > best)) { best = v; bestId = s.sensorId }
            }
            root.hottest = best; root.hottestId = bestId
        }
    }

    toolTipMainText: (gpu ? "GPU" : "CPU") + " — hottest sensor"
    toolTipSubText: hottestId ? hottestId + " (of " + sensorIds.length + ")" : "no temperature sensor found"

    compactRepresentation: Rectangle {
        id: chip
        readonly property real t: root.hottest
        radius: height / 2
        color: Qt.rgba(1, 1, 1, 0.08)
        border.color: Qt.alpha(root.heat(t), 0.5)
        border.width: 1
        implicitHeight: Math.round(Kirigami.Units.gridUnit * 1.1)
        implicitWidth: row.implicitWidth + Kirigami.Units.smallSpacing * 3
        Layout.minimumWidth: implicitWidth
        Layout.alignment: Qt.AlignVCenter
        Row {
            id: row
            anchors.centerIn: parent
            spacing: Kirigami.Units.smallSpacing
            PC3.Label {
                text: root.gpu ? "GPU" : "CPU"
                font.pixelSize: chip.height * 0.55
                font.weight: Font.DemiBold
                opacity: 0.7
            }
            PC3.Label {
                text: isNaN(chip.t) ? "–" : Math.round(chip.t) + "°"
                font.pixelSize: chip.height * 0.65
                color: root.heat(chip.t)
            }
        }
    }
    fullRepresentation: compactRepresentation
}
