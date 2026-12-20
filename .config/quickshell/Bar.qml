import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick

// Top floating bar in three islands: workspaces 1-9 and minimized windows, active window title
// and buttons, system figures + clock. A click on a figure opens the side panel, a click on the
// clock opens the dashboard.
PanelWindow {
    id: bar

    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(bar.screen)
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property UPowerDevice battery: UPower.displayDevice
    // The display device aggregates batteries and has no health figure: read it from the battery
    readonly property UPowerDevice laptopBattery: UPower.devices.values.find(d => d.isLaptopBattery) ?? null
    // Minimize (Super+N or the title button) parks windows on this special workspace
    readonly property var minimized: Hyprland.workspaces.values.find(w => w.name === "special:minimized")?.toplevels.values ?? []

    // Hyprland runs a Lua config: dispatch takes a Lua dispatcher expression. Its argument table
    // names the window by address, so a click acts on the window shown even if focus moved.
    function windowArgs(toplevel: HyprlandToplevel, fields: string): string {
        const address = toplevel?.address ?? "";
        const target = address === "" ? "" : `window = "address:${address.startsWith("0x") ? address : "0x" + address}"`;
        return "{ " + [fields, target].filter(s => s !== "").join(", ") + " }";
    }

    function dispatchOn(toplevel: HyprlandToplevel, dispatcher: string, fields: string): void {
        Hyprland.dispatch(`hl.dsp.${dispatcher}(${windowArgs(toplevel, fields)})`);
    }

    function duration(seconds: real): string {
        const minutes = Math.round(seconds / 60);
        return minutes < 60 ? `${minutes} min` : `${Math.floor(minutes / 60)} h ${String(minutes % 60).padStart(2, "0")}`;
    }

    function batteryDetails(): string {
        if (!battery)
            return "";
        let status = UPowerDeviceState.toString(battery.state);
        if (battery.state === UPowerDeviceState.Charging && battery.timeToFull > 0)
            status += ` · full in ${duration(battery.timeToFull)}`;
        else if (battery.state === UPowerDeviceState.Discharging && battery.timeToEmpty > 0)
            status += ` · ${duration(battery.timeToEmpty)} left · ${battery.changeRate.toFixed(1)} W`;
        const health = laptopBattery?.healthSupported ? `\nHealth ${Math.round(laptopBattery.healthPercentage)} % of design capacity` : "";
        return status + health;
    }

    // One aligned line per interface: kind, name, IPv4 address (or link state)
    function networkDetails(): string {
        const interfaces = SysInfo.interfaces;
        if (interfaces.length === 0)
            return "Offline";
        const kind = name => name.startsWith("en") ? "Ethernet" : name.startsWith("wl") ? "Wi-Fi" : /^(nordlynx|nordtun|wg|tun)/.test(name) ? "VPN" : "";
        const width = Math.max(...interfaces.map(i => i.name.length));
        return interfaces.map(i => {
            const wifi = i.name.startsWith("wl") && SysInfo.wifi >= 0 ? ` · ${SysInfo.wifi} %` : "";
            const address = i.ipv4 !== "" ? i.ipv4.split("/")[0] : i.state.toLowerCase();
            // Every interface with an address keeps a default route; the primary one carries the traffic
            const role = i.ipv4 === "" ? "" : i.primary ? " · in use" : " · standby";
            return `${kind(i.name).padEnd(8)}  ${i.name.padEnd(width)}  ${address}${wifi}${role}`;
        }).join("\n");
    }

    function gpuDetails(): string {
        const gpu = SysInfo.gpu;
        if (SysInfo.gpuState !== "active")
            return "Asleep: draws no power";
        if (!gpu)
            return "Awake";
        return `Load ${gpu.load} % · ${gpu.power.toFixed(1)} W · ${Math.round(gpu.temp)} °C\nVideo memory ${gpu.memUsed} of ${gpu.memTotal} MiB`;
    }

    function diskDetails(): string {
        const gib = bytes => (bytes / 1024 ** 3).toFixed(bytes < 10 * 1024 ** 3 ? 1 : 0);
        const width = Math.max(...SysInfo.disks.map(d => d.target.length));
        return SysInfo.disks.map(d => `${d.target.padEnd(width)}  ${gib(d.used)} GiB used · ${gib(d.size - d.used)} GiB free · ${Math.round(d.used / d.size * 100)} %`).join("\n");
    }

    function updateDetails(): string {
        const alerts = [];
        if (Updates.reboot.length > 0)
            alerts.push(`Reboot needed: new ${Updates.reboot.join(", new ")}`);
        if (Updates.vulnerable.length > 0)
            alerts.push(`Security fixes pending: ${Updates.vulnerable.join(", ")}`);
        return alerts.concat(packageLines()).join("\n");
    }

    function packageLines(): var {
        if (Updates.failed)
            return ["Check failed: offline?"];
        if (Updates.count === 0)
            return [Updates.checking ? "Checking…" : "Up to date"];
        const shown = 12;
        const packages = Updates.repo.concat(Updates.aur.map(line => line + " (AUR)"));
        const width = Math.max(...packages.map(line => line.indexOf(" ")));
        const lines = packages.slice(0, shown).map(line => {
            const [name, from, , to] = line.split(" ");
            return `${name.padEnd(width)}  ${from} → ${to}${line.endsWith("(AUR)") ? " (AUR)" : ""}`;
        });
        if (packages.length > shown)
            lines.push(`… and ${packages.length - shown} more`);
        // Decision D8: read the Hyprland release notes before upgrading it
        if (packages.some(line => line.startsWith("hyprland ")))
            lines.push("Hyprland upgrade: read its release notes first");
        return [`${Updates.repo.length} from the repos · ${Updates.aur.length} from the AUR`].concat(lines);
    }

    readonly property var profileNames: ["Power saver", "Balanced", "Performance"] // PowerProfile order

    function profileDetails(): string {
        const lines = [profileNames[PowerProfiles.profile]];
        if (PowerProfiles.degradationReason !== PerformanceDegradationReason.None)
            lines.push(`Performance degraded: ${PerformanceDegradationReason.toString(PowerProfiles.degradationReason)}`);
        for (const hold of PowerProfiles.holds)
            lines.push(`${hold.applicationId} holds ${profileNames[hold.profile]}: ${hold.reason}`);
        return lines.join("\n");
    }

    // Next (+1) or previous (-1) profile, skipping Performance where the hardware lacks it
    function stepProfile(step: int): void {
        const count = PowerProfiles.hasPerformanceProfile ? 3 : 2;
        PowerProfiles.profile = (PowerProfiles.profile + step + count) % count;
    }

    // ISO 8601 week number: the week belongs to the year of its Thursday
    function isoWeek(value: date): int {
        const day = new Date(Date.UTC(value.getFullYear(), value.getMonth(), value.getDate()));
        day.setUTCDate(day.getUTCDate() + 4 - (day.getUTCDay() || 7));
        const yearStart = new Date(Date.UTC(day.getUTCFullYear(), 0, 1));
        return Math.ceil(((day - yearStart) / 86400000 + 1) / 7);
    }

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

    // Keep awake: hypridle honours Wayland idle inhibitors. The inhibitor needs a visible surface:
    // it lapses while the bar is hidden (Super+B).
    IdleInhibitor {
        window: bar
        enabled: ShellState.keepAwake
    }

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
                    onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = ${workspace.number} })`)
                }
            }
        }

        // Left click brings the last minimized window back to this screen's workspace,
        // right click shows or hides all of them (like Super+Ctrl+N)
        Stat {
            visible: bar.minimized.length > 0
            icon: Icons.trayArrowUp
            value: String(bar.minimized.length)
            tint: Theme.purple
            onClicked: {
                const ws = bar.monitor?.activeWorkspace?.id;
                if (ws !== undefined)
                    bar.dispatchOn(bar.minimized[bar.minimized.length - 1], "window.move", `workspace = ${ws}`);
            }
            onRightClicked: Hyprland.dispatch(`hl.dsp.workspace.toggle_special("minimized")`)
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
        visible: shown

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

        // Window buttons, in place of awesome's title bars (no title bars under Hyprland)
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            IconButton {
                idleColor: Theme.grey
                font.pixelSize: Theme.fontSize + 4
                text: Icons.windowFloat
                onClicked: bar.dispatchOn(titleIsland.window, "window.float", `action = "toggle"`)
            }

            IconButton {
                idleColor: Theme.grey
                font.pixelSize: Theme.fontSize + 4
                text: Icons.windowMinimize
                onClicked: bar.dispatchOn(titleIsland.window, "window.move", `workspace = "special:minimized", follow = false`)
            }

            IconButton {
                idleColor: Theme.grey
                font.pixelSize: Theme.fontSize + 4
                text: Icons.windowMaximize
                onClicked: bar.dispatchOn(titleIsland.window, "window.fullscreen", `mode = "maximized"`)
            }

            IconButton {
                idleColor: Theme.grey
                hoverColor: Theme.red
                font.pixelSize: Theme.fontSize + 4
                text: Icons.windowClose
                onClicked: bar.dispatchOn(titleIsland.window, "window.close", "")
            }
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
            tooltip: "CPU usage"
            details: `Load average ${SysInfo.load} (${SysInfo.threads} threads)`
            hint: "Click: quick settings"
            onClicked: ShellState.panelOpen = !ShellState.panelOpen
        }

        Stat {
            readonly property bool awake: SysInfo.gpuState === "active"

            icon: Icons.gpu
            value: SysInfo.gpu ? SysInfo.gpu.load + "%" : ""
            tint: awake ? Theme.purple : Theme.grey
            tooltip: "NVIDIA GPU"
            details: bar.gpuDetails()
            hint: "Run a program on it: prime-run <command>"
            onClicked: ShellState.panelOpen = !ShellState.panelOpen
        }

        Stat {
            icon: Icons.memory
            value: Math.round(SysInfo.mem * 100) + "%"
            tint: Theme.yellow
            tooltip: "Memory"
            details: `${SysInfo.memUsed.toFixed(1)} of ${SysInfo.memTotal.toFixed(1)} GiB used` + (SysInfo.swapTotal > 0 ? `\nSwap ${SysInfo.swapUsed.toFixed(1)} of ${SysInfo.swapTotal.toFixed(1)} GiB` : "")
            hint: "Click: quick settings"
            onClicked: ShellState.panelOpen = !ShellState.panelOpen
        }

        Stat {
            icon: Icons.harddisk
            value: Math.round(SysInfo.disk * 100) + "%"
            tint: Theme.magenta
            tooltip: "Disk space"
            details: bar.diskDetails()
            hint: "Click: quick settings"
            onClicked: ShellState.panelOpen = !ShellState.panelOpen
        }

        Stat {
            icon: Icons.thermometer
            value: Math.round(SysInfo.temp) + "°"
            tint: Theme.orange
            tooltip: "CPU temperature"
            details: "Package sensor (coretemp)" + (SysInfo.fans.length === 0 ? "" : SysInfo.fans.every(f => f === 0) ? "\nFans stopped" : `\nFans ${SysInfo.fans.join(" · ")} rpm`)
            hint: "Click: quick settings"
            onClicked: ShellState.panelOpen = !ShellState.panelOpen
        }

        Stat {
            readonly property bool muted: bar.sink?.audio?.muted ?? false

            icon: muted ? Icons.volumeOff : Icons.volume
            value: muted ? "" : Math.round((bar.sink?.audio?.volume ?? 0) * 100) + "%"
            tint: Theme.blue
            tooltip: "Volume"
            details: (bar.sink?.description || "No output device") + "\n" + (muted ? "Muted" : Math.round((bar.sink?.audio?.volume ?? 0) * 100) + " %")
            hint: "Scroll: ±5 % · click: quick settings"
            onClicked: ShellState.panelOpen = !ShellState.panelOpen
            onScrolled: steps => {
                if (bar.sink?.audio)
                    bar.sink.audio.volume = Math.max(0, Math.min(1, bar.sink.audio.volume + steps * 0.05));
            }
        }

        Stat {
            icon: SysInfo.ethernet ? Icons.ethernet : SysInfo.wifi < 0 ? Icons.wifiOff : Icons.wifiStrength(SysInfo.wifi)
            tint: Theme.green
            tooltip: "Network"
            details: bar.networkDetails()
            hint: "Click: quick settings"
            onClicked: ShellState.panelOpen = !ShellState.panelOpen
        }

        Stat {
            readonly property bool charging: bar.battery?.state === UPowerDeviceState.Charging
            readonly property real level: bar.battery?.percentage ?? 0 // 0..1

            visible: bar.battery?.isLaptopBattery ?? false
            icon: charging ? Icons.batteryCharging : Icons.battery
            value: Math.round(level * 100) + "%"
            tint: level < 0.15 && !charging ? Theme.red : Theme.cyan
            tooltip: "Battery"
            details: bar.batteryDetails()
            hint: "Click: quick settings"
            onClicked: ShellState.panelOpen = !ShellState.panelOpen
        }

        Stat {
            icon: [Icons.powerSaver, Icons.balanced, Icons.performance][PowerProfiles.profile]
            tint: [Theme.green, Theme.fg, Theme.red][PowerProfiles.profile]
            tooltip: "Power profile"
            details: bar.profileDetails()
            hint: "Click: next profile · right click: previous"
            onClicked: bar.stepProfile(1)
            onRightClicked: bar.stepProfile(-1)
        }

        Stat {
            icon: ShellState.keepAwake ? Icons.coffee : Icons.coffeeOutline
            tint: ShellState.keepAwake ? Theme.yellow : Theme.grey
            tooltip: "Keep awake"
            details: ShellState.keepAwake ? "On: no lock, screen blanking or suspend when idle" : "Off: hypridle locks and blanks the screens when idle"
            hint: "Click: toggle"
            onClicked: ShellState.keepAwake = !ShellState.keepAwake
        }

        Stat {
            icon: Icons.archLinux
            value: Updates.failed ? "?" : Updates.count > 0 ? String(Updates.count) : ""
            // Orange: reboot owed, red: security fixes pending
            tint: Updates.reboot.length > 0 ? Theme.orange : Updates.vulnerable.length > 0 ? Theme.red : Updates.count > 0 ? Theme.blue : Theme.grey
            tooltip: "Package updates"
            details: bar.updateDetails()
            hint: "Click: upgrade in a terminal · right click: check now"
            onClicked: Updates.upgrade()
            onRightClicked: Updates.check()
        }

        Stat {
            icon: Icons.keyboard
            tint: Theme.grey
            tooltip: "Key bindings"
            tooltipBody: Component {
                KeybindsSheet {}
            }
            hint: "Click: searchable list (also Super+S)"
            onClicked: Quickshell.execDetached(["hypr-keys"])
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
                    id: trayArea
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    hoverEnabled: true
                    onPressed: trayTip.dismiss()
                    onClicked: mouse => {
                        if (mouse.button === Qt.LeftButton && !trayItem.modelData.onlyMenu) {
                            trayItem.modelData.activate();
                        } else if (trayItem.modelData.hasMenu) {
                            const p = trayItem.mapToItem(null, 0, trayItem.height);
                            trayItem.modelData.display(bar, p.x, p.y);
                        }
                    }
                }

                Tooltip {
                    id: trayTip
                    target: trayItem
                    hovered: trayArea.containsMouse
                    // Slack leaves its title empty: fall back to the first word of its id
                    title: trayItem.modelData.title || trayItem.modelData.id.split(/[_-]/)[0]
                    // The description may hold markup: show its text only
                    details: [trayItem.modelData.tooltipTitle, trayItem.modelData.tooltipDescription.replace(/<[^>]*>/g, "")].filter(line => line !== "" && line !== trayTip.title).join("\n")
                    hint: trayItem.modelData.onlyMenu ? "Click: menu" : trayItem.modelData.hasMenu ? "Click: open · right click: menu" : "Click: open"
                    tint: Theme.fg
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
                id: clockArea
                anchors.fill: parent
                hoverEnabled: true
                onPressed: clockTip.dismiss()
                onClicked: ShellState.dashboardOpen = !ShellState.dashboardOpen
            }

            Tooltip {
                id: clockTip
                target: clockArea
                hovered: clockArea.containsMouse
                title: Qt.formatDateTime(clock.date, "dddd d MMMM yyyy")
                details: `Week ${bar.isoWeek(clock.date)}`
                hint: "Click: dashboard"
            }
        }
    }
}
