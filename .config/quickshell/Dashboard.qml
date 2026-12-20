import Quickshell
import Quickshell.Services.Mpris
import QtQuick

// Dashboard under the bar, opened by a click on the clock or Alt+C: time and date, month
// calendar, media player (MPRIS), CPU/RAM/temperature gauges. Weather is left out (needs a
// provider and a location).
PanelWindow {
    id: dashboard

    readonly property var players: Mpris.players.values
    readonly property MprisPlayer player: players.find(p => p.isPlaying) ?? players[0] ?? null

    visible: ShellState.dashboardOpen
    anchors.top: true
    margins.top: Theme.gap
    exclusiveZone: 0
    implicitWidth: 840 // 200 + 222 (calendar) + 300 + 2 × 32 spacing + 2 × 20 margins = 826
    implicitHeight: 250
    color: "transparent"
    focusable: true

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.bgAlt
        radius: Theme.radius
        border.width: 1
        border.color: Theme.bgHighlight
        focus: true
        Keys.onEscapePressed: ShellState.dashboardOpen = false

        Row {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 32

            Column {
                width: 200
                spacing: 4

                Text {
                    text: Qt.formatDateTime(clock.date, "HH:mm")
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: 64
                    font.weight: Font.Light
                }

                Text {
                    text: Qt.formatDateTime(clock.date, "dddd d MMMM")
                    color: Theme.grey
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }
            }

            Grid {
                id: calendar

                readonly property date today: clock.date
                readonly property int year: today.getFullYear()
                readonly property int month: today.getMonth()
                readonly property int offset: (new Date(year, month, 1).getDay() + 6) % 7 // weeks start on Monday
                readonly property int days: new Date(year, month + 1, 0).getDate()

                columns: 7
                spacing: 2

                Repeater {
                    model: ["M", "T", "W", "T", "F", "S", "S"]

                    delegate: Text {
                        required property string modelData

                        width: 30
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        color: Theme.grey
                        font.family: Theme.font
                        font.pixelSize: 12
                    }
                }

                Repeater {
                    model: 42

                    delegate: Rectangle {
                        id: day

                        required property int index
                        readonly property int number: index - calendar.offset + 1
                        readonly property bool inMonth: number >= 1 && number <= calendar.days
                        readonly property bool isToday: inMonth && number === calendar.today.getDate()

                        width: 30
                        height: 26
                        radius: 6
                        color: isToday ? Theme.accent : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: day.inMonth ? day.number : ""
                            color: day.isToday ? Theme.bg : Theme.fg
                            font.family: Theme.font
                            font.pixelSize: 12
                        }
                    }
                }
            }

            Column {
                width: 300
                spacing: 18

                Column {
                    width: parent.width
                    spacing: 6

                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: dashboard.player?.trackTitle || "Nothing playing"
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        font.bold: true
                    }

                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        visible: text !== ""
                        text: dashboard.player?.trackArtist ?? ""
                        color: Theme.grey
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 1
                    }

                    Row {
                        visible: dashboard.player !== null
                        spacing: 20

                        IconButton {
                            text: Icons.previous
                            onClicked: dashboard.player.previous()
                        }

                        IconButton {
                            text: dashboard.player?.isPlaying ? Icons.pause : Icons.play
                            onClicked: dashboard.player.togglePlaying()
                        }

                        IconButton {
                            text: Icons.next
                            onClicked: dashboard.player.next()
                        }
                    }
                }

                Row {
                    spacing: 20

                    Ring {
                        value: SysInfo.cpu
                        tint: Theme.red
                        label: "CPU"
                    }

                    Ring {
                        value: SysInfo.mem
                        tint: Theme.yellow
                        label: "RAM"
                    }

                    Ring {
                        value: SysInfo.temp / 100
                        tint: Theme.orange
                        label: Math.round(SysInfo.temp) + "°"
                    }
                }
            }
        }
    }
}
