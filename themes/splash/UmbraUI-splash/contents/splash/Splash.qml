import QtQuick 2.5
// UmbraUI splash: blurred wallpaper (as on the login screen), only a quiet progress bar, no logo
Rectangle {
    id: root
    color: "#1e1e1e"
    Image { anchors.fill: parent; source: "images/background.jpg"; fillMode: Image.PreserveAspectCrop }
    property int stage
    onStageChanged: if (stage == 1) intro.running = true
    Image {
        id: busy
        opacity: 0
        anchors.centerIn: parent
        source: "images/loading-00.svg"
        sourceSize.width: 28; sourceSize.height: 28
        RotationAnimator on rotation { from: 0; to: 360; duration: 900; loops: Animation.Infinite }
    }
    OpacityAnimator { id: intro; running: false; target: busy; from: 0; to: 0.7; duration: 800; easing.type: Easing.InOutQuad }
}
