import Quickshell
import Quickshell.Services.Notifications
import QtQuick

// Notification popups, top right, below the bar (other exclusive zones are respected).
// A popup hides after its timeout (6 s by default; critical ones stay) and remains in the history.
PanelWindow {
    anchors {
        top: true
        right: true
    }
    margins {
        top: Theme.gap
        right: Theme.gap
    }
    exclusiveZone: 0
    implicitWidth: 400
    implicitHeight: Math.max(1, stack.implicitHeight)
    color: "transparent"
    visible: Notifs.popups.length > 0

    Column {
        id: stack
        width: parent.width
        spacing: Theme.gap

        Repeater {
            model: Notifs.popups

            delegate: NotificationCard {
                id: popup

                required property var modelData

                notification: modelData
                width: stack.width
                onCloseRequested: Notifs.hidePopup(modelData)

                Timer {
                    running: popup.modelData.urgency !== NotificationUrgency.Critical
                    interval: (popup.modelData.expireTimeout > 0 ? popup.modelData.expireTimeout : 6) * 1000
                    onTriggered: Notifs.hidePopup(popup.modelData)
                }

                Connections {
                    target: popup.modelData
                    function onClosed() {
                        Notifs.hidePopup(popup.modelData);
                    }
                }
            }
        }
    }
}
