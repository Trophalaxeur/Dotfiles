pragma Singleton
import Quickshell
import Quickshell.Services.Notifications
import QtQuick

// Notification server (replaces awesome's naughty). Popups: NotificationPopups.qml,
// history: SidePanel.qml. Every notification is tracked, so it stays in the history.
Singleton {
    id: root

    property var popups: [] // newest first
    readonly property var history: server.trackedNotifications.values

    NotificationServer {
        id: server

        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        actionsSupported: true
        imageSupported: true

        onNotification: notification => {
            notification.tracked = true;
            if (!ShellState.dnd || notification.urgency === NotificationUrgency.Critical)
                root.popups = [notification, ...root.popups];
        }
    }

    function hidePopup(notification) {
        root.popups = root.popups.filter(n => n && n !== notification);
    }

    function clearAll() {
        root.popups = [];
        for (const n of [...server.trackedNotifications.values])
            n.dismiss();
    }
}
