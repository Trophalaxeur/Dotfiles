//@ pragma UseQApplication
// UseQApplication: tray menus are shown as platform menus, which need a QApplication.
import Quickshell
import Quickshell.Io
import QtQuick

// Quickshell entry point: bar and wallpaper on every screen, notifications, side panel, dashboard.
// IPC (used by Hyprland binds): quickshell ipc call bar|panel|dashboard toggle
ShellRoot {
    Variants {
        model: Quickshell.screens

        delegate: Scope {
            id: perScreen

            required property ShellScreen modelData

            Wallpaper {
                screen: perScreen.modelData
            }

            Bar {
                screen: perScreen.modelData
            }
        }
    }

    NotificationPopups {}

    SidePanel {}

    Dashboard {}

    IpcHandler {
        target: "bar"

        function toggle(): void {
            ShellState.barVisible = !ShellState.barVisible;
        }
    }

    IpcHandler {
        target: "panel"

        function toggle(): void {
            ShellState.panelOpen = !ShellState.panelOpen;
        }
    }

    IpcHandler {
        target: "dashboard"

        function toggle(): void {
            ShellState.dashboardOpen = !ShellState.dashboardOpen;
        }
    }
}
