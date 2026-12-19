import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick

// Quick settings, full-height panel on the right: Wi-Fi (iwd), Bluetooth, do not disturb, volume,
// brightness, notification history. Opened from the bar figures or `quickshell ipc call panel toggle`.
PanelWindow {
    id: panel

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property var adapter: Bluetooth.defaultAdapter

    visible: ShellState.panelOpen
    anchors {
        top: true
        right: true
        bottom: true
    }
    margins {
        top: Theme.gap
        right: Theme.gap
        bottom: Theme.gap
    }
    exclusiveZone: 0
    implicitWidth: 400
    color: "transparent"
    focusable: true

    onVisibleChanged: {
        if (visible) {
            wifi.refresh();
            backlight.refresh();
        }
    }

    PwObjectTracker {
        objects: [panel.sink]
    }

    // iwd through iwctl (no NetworkManager on thallium); the wheel group may drive iwd over D-Bus
    Item {
        id: wifi

        property bool powered: false
        property string network: ""

        function refresh() {
            query.running = true;
        }

        function toggle() {
            setPower.command = ["iwctl", "device", "wlan0", "set-property", "Powered", powered ? "off" : "on"];
            setPower.running = true;
        }

        Process {
            id: query
            command: ["sh", "-c", "iwctl device wlan0 show; iwctl station wlan0 show"]
            stdout: StdioCollector {
                onStreamFinished: {
                    const clean = text.replace(/\x1b\[[0-9;]*m/g, ""); // iwctl colours its output
                    wifi.powered = /Powered\s+on/.test(clean);
                    const m = clean.match(/Connected network\s+(.+?)\s*$/m);
                    wifi.network = m ? m[1] : "";
                }
            }
        }

        Process {
            id: setPower
            onExited: wifi.refresh()
        }
    }

    // Laptop panel backlight through brightnessctl (systemd-logind, no video group needed)
    Item {
        id: backlight

        property real level: 0
        property real applied: -1

        function refresh() {
            get.running = true;
        }

        function set(value) {
            level = value;
            if (!apply.running)
                push();
        }

        // One brightnessctl at a time; the value reached while it ran is applied when it exits
        function push() {
            applied = level;
            apply.command = ["brightnessctl", "-q", "set", Math.max(1, Math.round(level * 100)) + "%"];
            apply.running = true;
        }

        Process {
            id: get
            command: ["brightnessctl", "-m", "-c", "backlight"]
            stdout: StdioCollector {
                // "intel_backlight,backlight,12000,50%,24000"
                onStreamFinished: backlight.level = Number(text.split(",")[3]?.replace("%", "") ?? 0) / 100
            }
        }

        Process {
            id: apply
            onExited: {
                if (backlight.applied !== backlight.level)
                    backlight.push();
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.bgAlt
        radius: Theme.radius
        border.width: 1
        border.color: Theme.bgHighlight
        focus: true
        Keys.onEscapePressed: ShellState.panelOpen = false

        Column {
            id: settings

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 16
            }
            spacing: 16

            Item {
                width: parent.width
                height: 28

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Quick settings"
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 2
                    font.bold: true
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 16

                    IconButton {
                        text: Icons.lock
                        onClicked: {
                            ShellState.panelOpen = false;
                            Quickshell.execDetached(["loginctl", "lock-session"]);
                        }
                    }

                    IconButton {
                        text: Icons.close
                        onClicked: ShellState.panelOpen = false
                    }
                }
            }

            Row {
                width: parent.width
                spacing: 8

                Toggle {
                    width: (parent.width - 16) / 3
                    icon: Icons.wifi
                    label: "Wi-Fi"
                    detail: wifi.network
                    checked: wifi.powered
                    onToggled: wifi.toggle()
                }

                Toggle {
                    width: (parent.width - 16) / 3
                    enabled: panel.adapter !== null
                    icon: Icons.bluetooth
                    label: "Bluetooth"
                    checked: panel.adapter?.enabled ?? false
                    onToggled: panel.adapter.enabled = !panel.adapter.enabled
                }

                Toggle {
                    width: (parent.width - 16) / 3
                    icon: ShellState.dnd ? Icons.bellOff : Icons.bell
                    label: "Do not disturb"
                    checked: ShellState.dnd
                    onToggled: ShellState.dnd = !ShellState.dnd
                }
            }

            Slider {
                width: parent.width
                icon: (panel.sink?.audio?.muted ?? false) ? Icons.volumeOff : Icons.volume
                value: panel.sink?.audio?.volume ?? 0
                onMoved: value => {
                    if (panel.sink?.audio)
                        panel.sink.audio.volume = value;
                }
            }

            Slider {
                width: parent.width
                icon: Icons.brightness
                value: backlight.level
                onMoved: value => backlight.set(value)
            }

            Item {
                width: parent.width
                height: 24

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Notifications"
                    color: Theme.grey
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }

                IconButton {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Notifs.history.length > 0
                    text: Icons.clear
                    onClicked: Notifs.clearAll()
                }
            }
        }

        ListView {
            anchors {
                left: parent.left
                right: parent.right
                top: settings.bottom
                bottom: parent.bottom
                margins: 16
            }
            clip: true
            spacing: 8
            model: [...Notifs.history].reverse() // newest first

            delegate: NotificationCard {
                required property var modelData

                width: ListView.view.width
                notification: modelData
                onCloseRequested: modelData.dismiss()
            }
        }
    }
}
