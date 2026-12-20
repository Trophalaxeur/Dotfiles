pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Pending package updates, checked at start, every hour and after an upgrade started from the bar.
// Repos: checkupdates (pacman-contrib) syncs its own copy of the databases, without root. AUR: yay.
// Also the maintenance routine's other checks: packages with a security fix (arch-audit) and a
// reboot owed to an upgraded kernel or NVIDIA driver.
Singleton {
    id: root

    property var repo: []      // "name old-version -> new-version"
    property var aur: []
    property bool failed: false // the repo check failed, usually offline
    property var vulnerable: [] // installed packages with a fixed version available
    property var reboot: []     // why a reboot is needed: "kernel", "NVIDIA driver"
    readonly property bool checking: checker.running
    readonly property int count: repo.length + aur.length

    function check(): void {
        checker.running = true;
    }

    // Upgrade in a terminal along the maintenance routine: unread Arch news first, then the
    // upgrade, then the new .pacnew files to merge
    function upgrade(): void {
        upgrader.running = true;
    }

    Timer {
        interval: 3600 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.check()
    }

    // The network may not be up yet (session start, resume): retry sooner after a failure
    Timer {
        interval: 5 * 60 * 1000
        running: root.failed
        repeat: true
        onTriggered: root.check()
    }

    Process {
        id: checker
        // Sections separated by "--- <name>". checkupdates exits with 2 when nothing is pending and
        // 1 on failure. Reboot: the running kernel's modules are gone once a new kernel is
        // installed; the loaded NVIDIA module differs from nvidia-utils after a driver upgrade.
        command: ["sh", "-c", [
                "checkupdates 2>/dev/null; echo \"--- status $?\"",
                "yay -Qua 2>/dev/null; echo '--- audit'",
                "arch-audit -u -f '%n' 2>/dev/null; echo '--- reboot'",
                "[ -d \"/usr/lib/modules/$(uname -r)\" ] || echo kernel",
                "if [ -r /sys/module/nvidia/version ]; then [ \"$(cat /sys/module/nvidia/version)\" = \"$(pacman -Q nvidia-utils | cut -d' ' -f2 | cut -d- -f1)\" ] || echo 'NVIDIA driver'; fi"
            ].join("; ")]
        stdout: StdioCollector {
            onStreamFinished: {
                const [repoPart, aurPart, auditPart, rebootPart] = text.split(/^--- .*$/m);
                const lines = part => part.trim().split("\n").filter(line => line !== "");
                root.repo = lines(repoPart).filter(line => line.includes(" -> "));
                // yay appends the age of the AUR release: "postman-bin 1-1 -> 2-1 [1d13h]"
                root.aur = lines(aurPart).filter(line => line.includes(" -> ")).map(line => line.replace(/\s+\[[^\]]*\]$/, ""));
                root.failed = /^--- status 1$/m.test(text);
                root.vulnerable = lines(auditPart);
                root.reboot = lines(rebootPart);
            }
        }
    }

    Process {
        id: upgrader
        command: ["kitty", "--title", "System upgrade", "sh", "-c", "yay -Pw; yay -Syu; echo; echo 'New .pacnew files:'; pacdiff -o; printf '\\nPress Enter to close'; read -r _"]
        onExited: root.check()
    }
}
