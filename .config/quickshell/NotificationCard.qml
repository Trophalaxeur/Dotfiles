import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import QtQuick

// One notification: app icon or image, summary, body, action buttons
Rectangle {
    id: card

    property Notification notification
    signal closeRequested

    readonly property string iconSource: {
        const n = card.notification;
        if (!n)
            return "";
        if (n.image !== "")
            return n.image;
        if (n.appIcon.startsWith("/"))
            return "file://" + n.appIcon;
        return n.appIcon !== "" ? Quickshell.iconPath(n.appIcon, true) : "";
    }

    implicitHeight: content.implicitHeight + 24
    radius: Theme.radius
    color: Theme.bgAlt
    border.width: 1
    border.color: notification?.urgency === NotificationUrgency.Critical ? Theme.red : Theme.bgHighlight

    Row {
        id: content

        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: 12
        }
        spacing: 12

        IconImage {
            id: icon
            visible: card.iconSource !== ""
            implicitSize: 40
            source: card.iconSource
        }

        Column {
            width: content.width - (icon.visible ? icon.width + content.spacing : 0)
            spacing: 4

            Item {
                width: parent.width
                height: summary.implicitHeight

                Text {
                    id: summary
                    anchors.left: parent.left
                    anchors.right: closeButton.left
                    anchors.rightMargin: 8
                    elide: Text.ElideRight
                    text: card.notification?.summary ?? ""
                    textFormat: Text.PlainText
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    font.bold: true
                }

                IconButton {
                    id: closeButton
                    anchors.right: parent.right
                    font.pixelSize: 16
                    text: Icons.close
                    onClicked: card.closeRequested()
                }
            }

            Text {
                width: parent.width
                visible: text !== ""
                text: card.notification?.body ?? ""
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
                color: Theme.grey
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 1
            }

            Row {
                spacing: 8
                visible: (card.notification?.actions.length ?? 0) > 0

                Repeater {
                    model: card.notification?.actions ?? []

                    delegate: Rectangle {
                        id: action

                        required property NotificationAction modelData

                        width: label.implicitWidth + 20
                        height: 28
                        radius: 6
                        color: area.containsMouse ? Theme.accent : Theme.bgHighlight

                        Text {
                            id: label
                            anchors.centerIn: parent
                            text: action.modelData.text
                            color: area.containsMouse ? Theme.bg : Theme.fg
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 2
                        }

                        MouseArea {
                            id: area
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: action.modelData.invoke()
                        }
                    }
                }
            }
        }
    }
}
