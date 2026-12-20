pragma Singleton
import Quickshell

// Shell-wide state, changed by the bar and by `quickshell ipc call <target> toggle` (shell.qml)
Singleton {
    property bool barVisible: true
    property bool panelOpen: false
    property bool dashboardOpen: false
    property bool dnd: false // do not disturb: only critical notifications pop up
    property bool keepAwake: false // idle inhibitor on every bar: hypridle neither locks nor blanks
}
