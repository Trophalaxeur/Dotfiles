import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import Quickshell.Widgets
import QtQuick

// Top floating bar in three islands: workspaces 1-9, active window title, system figures + clock.
// A click on a figure opens the side panel, a click on the clock opens the dashboard.
PanelWindow {
    id: bar

    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(bar.screen)
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property UPowerDevice battery: UPower.displayDevice

    visible: ShellState.barVisible
    anchors {
        top: true
        left: true
        right: true
    }
    margins {
        top: Theme.gap
        left: Theme.gap
        right: Theme.gap
    }
    implicitHeight: 38
    color: "transparent"

    // Pipewire node properties stay empty unless the node is tracked
    PwObjectTracker {
        objects: [bar.sink]
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Island {
        anchors {
            left: parent.left
            top: parent.top
            bottom: parent.bottom
        }
        spacing: 4

        Repeater {
            model: 9

            delegate: Rectangle {
                id: workspace

                required property int index
                readonly property int number: index + 1
                readonly property HyprlandWorkspace ws: Hyprland.workspaces.values.find(w => w.id === number) ?? null
                readonly property bool active: bar.monitor?.activeWorkspace?.id === number
                readonly property bool occupied: (ws?.toplevels.values.length ?? 0) > 0

                anchors.verticalCenter: parent.verticalCenter
                width: 26
                height: 26
                radius: 7
                color: active ? Theme.accent : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: workspace.number
                    color: workspace.active ? Theme.bg : workspace.ws?.urgent ? Theme.red : workspace.occupied ? Theme.fg : Theme.grey
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    font.bold: true
                }

                MouseArea {
                    anchors.fill: parent
                    // Hyprland runs a Lua config: dispatch takes a Lua dispatcher expression
                    onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = ${workspace.number} })`)
                }
            }
        }
    }

    Island {
        id: titleIsland

        // Title of the focused window, only on the bar of the screen that shows it
        readonly property var window: Hyprland.activeToplevel
        readonly property bool shown: window !== null && bar.monitor !== null && window.workspace?.id === bar.monitor.activeWorkspace?.id

        anchors {
            horizontalCenter: parent.horizontalCenter
            top: parent.top
            bottom: parent.bottom
        }
        visible: shown && title.text !== ""

        Text {
            id: title
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, bar.width * 0.35)
            elide: Text.ElideRight
            text: titleIsland.window?.title ?? ""
            color: Theme.grey
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }
    }

    Island {
        anchors {
            right: parent.right
            top: parent.top
            bottom: parent.bottom
        }

        Stat {
            icon: Icons.cpu
            value: Math.round(SysInfo.cpu * 100) + "%"
            tint: Theme.red
            onClicked: ShellState.panelOpen = !ShellState.panelOpen
        }

        Stat {
            icon: Icons.memory
            value: Math.round(SysInfo.mem * 100) + "%"
            tint: Theme.yellow
            onClicked: ShellState.panelOpen = !ShellState.panelOpen
        }

        Stat {
            icon: Icons.thermometer
            value: Math.round(SysInfo.temp) + "°"
            tint: Theme.orange
            onClicked: ShellState.panelOpen = !ShellState.panelOpen
        }

        Stat {
            readonly property bool muted: bar.sink?.audio?.muted ?? false

            icon: muted ? Icons.volumeOff : Icons.volume
            value: muted ? "" : Math.round((bar.sink?.audio?.volume ?? 0) * 100) + "%"
            tint: Theme.blue
            onClicked: ShellState.panelOpen = !ShellState.panelOpen
            onScrolled: steps => {
                if (bar.sink?.audio)
                    bar.sink.audio.volume = Math.max(0, Math.min(1, bar.sink.audio.volume + steps * 0.05));
            }
        }

        Stat {
            icon: SysInfo.ethernet ? Icons.ethernet : SysInfo.wifi < 0 ? Icons.wifiOff : Icons.wifiStrength(SysInfo.wifi)
            tint: Theme.green
            onClicked: ShellState.panelOpen = !ShellState.panelOpen
        }

        Stat {
            readonly property bool charging: bar.battery?.state === UPowerDeviceState.Charging
            readonly property real level: bar.battery?.percentage ?? 0 // 0..1

            visible: bar.battery?.isLaptopBattery ?? false
            icon: charging ? Icons.batteryCharging : Icons.battery
            value: Math.round(level * 100) + "%"
            tint: level < 0.15 && !charging ? Theme.red : Theme.cyan
            onClicked: ShellState.panelOpen = !ShellState.panelOpen
        }

        Repeater {
            model: SystemTray.items

            delegate: IconImage {
                id: trayItem

                required property SystemTrayItem modelData

                anchors.verticalCenter: parent.verticalCenter
                implicitSize: 18
                source: modelData.icon

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.LeftButton && !trayItem.modelData.onlyMenu) {
                            trayItem.modelData.activate();
                        } else if (trayItem.modelData.hasMenu) {
                            const p = trayItem.mapToItem(null, 0, trayItem.height);
                            trayItem.modelData.display(bar, p.x, p.y);
                        }
                    }
                }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(clock.date, "HH:mm")
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            font.bold: true

            MouseArea {
                anchors.fill: parent
                onClicked: ShellState.dashboardOpen = !ShellState.dashboardOpen
            }
        }
    }
}
