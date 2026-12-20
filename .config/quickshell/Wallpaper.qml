import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.UPower
import Quickshell.Wayland
import QtQuick

// Animated circuit board on the background layer. wallpaper/circuit.png is the static picture;
// the shader wallpaper/circuit.frag runs light pulses along its traces, using the trace data in
// circuit-data.png and circuit-glow.png (all three made by wallpaper/generate.py).
// The pulses run only when they can be seen: no window on this screen's workspace, on AC power.
// Otherwise, or if the shader fails, the static picture shows.
PanelWindow {
    id: wallpaper

    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(wallpaper.screen)
    readonly property bool animated: !UPower.onBattery && (monitor?.activeWorkspace?.toplevels.values.length ?? 1) === 0
    readonly property real pictureAspect: 3440 / 1440

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "qs-wallpaper"
    color: Theme.bg

    Image {
        id: still
        anchors.fill: parent
        source: Qt.resolvedUrl("wallpaper/circuit.png")
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    ShaderEffect {
        id: pulses

        readonly property real aspect: width / Math.max(1, height)

        // Shader inputs: names match circuit.frag
        property var picture: still
        property var traceData: Image {
            source: Qt.resolvedUrl("wallpaper/circuit-data.png")
            smooth: false // the pixels hold numbers: no filtering
            asynchronous: true
        }
        property var traceGlow: Image {
            source: Qt.resolvedUrl("wallpaper/circuit-glow.png")
            asynchronous: true
        }
        property real time: 0
        property real speed: 6      // cells per second
        property real density: 0.35 // share of traces carrying pulses
        // The textures hold the whole picture: show its centre, as PreserveAspectCrop does
        property vector2d cropScale: aspect < wallpaper.pictureAspect ? Qt.vector2d(aspect / wallpaper.pictureAspect, 1) : Qt.vector2d(1, wallpaper.pictureAspect / aspect)
        property vector2d cropOffset: Qt.vector2d((1 - cropScale.x) / 2, (1 - cropScale.y) / 2)

        anchors.fill: parent
        visible: wallpaper.animated
        fragmentShader: Qt.resolvedUrl("wallpaper/circuit.frag.qsb")
    }

    // 30 updates per second: each update redraws the whole screen in Quickshell and Hyprland,
    // and 60 cost about a fifth of a core. Pulse speed is time-based, so it does not change.
    // The clock wraps every 9000 s, a multiple of the shader's 9 s cycle, so its float time
    // stays precise.
    Timer {
        readonly property real start: Date.now()

        interval: 33
        repeat: true
        running: wallpaper.animated
        onTriggered: pulses.time = ((Date.now() - start) / 1000) % 9000
    }
}
