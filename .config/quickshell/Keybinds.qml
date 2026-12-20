pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick

// Hyprland key bindings that have a description, in binds.lua order, read from `hyprctl -j binds`
// at start and after each config reload. Binds sharing a description are merged into one row, and
// numbered series (Workspace 1 … 9) into a single "1…9" row.
Singleton {
    id: root

    property var rows: [] // { keys, description }

    // modmask bits, in display order
    readonly property var modifiers: [[64, "Super"], [4, "Ctrl"], [8, "Alt"], [1, "Shift"]]
    readonly property var keyNames: ({
            "space": "Space",
            "Return": "Enter",
            "Escape": "Esc",
            "equal": "=",
            "minus": "-",
            "Left": "←",
            "Right": "→"
        })

    function keyName(bind: var): string {
        // Digit-row binds are made by keycode (layout independent): keycodes 10-18 are 1-9
        if (bind.key === "" && bind.keycode >= 10 && bind.keycode <= 18)
            return String(bind.keycode - 9);
        if (bind.key.startsWith("XF86"))
            return bind.key.slice(4).replace(/([a-z])([A-Z])/g, "$1 $2"); // "Audio Raise Volume"
        return keyNames[bind.key] ?? bind.key;
    }

    function format(binds: var): var {
        const rows = [];
        for (const bind of binds.filter(b => b.has_description)) {
            const mods = modifiers.filter(([bit]) => bind.modmask & bit).map(([, name]) => name);
            const key = keyName(bind);
            // "Workspace 3" on Super + 3: part of a numbered series
            const match = /^(.*\D)(\d)$/.exec(bind.description);
            const series = match && match[2] === key ? match[1] : null;
            const run = series ? rows.find(row => row.series === series && row.mods === mods.join() && Number(row.to) + 1 === Number(key)) : null;
            if (run) {
                run.to = key;
                run.keys = [...mods, `${run.from}…${key}`].join(" + ");
                run.description = `${series}${run.from}…${key}`;
                continue;
            }
            const twin = rows.find(row => row.description === bind.description);
            if (twin) {
                twin.keys += " / " + [...mods, key].join(" + ");
                continue;
            }
            rows.push({
                keys: [...mods, key].join(" + "),
                description: bind.description,
                series: series,
                mods: mods.join(),
                from: key,
                to: key
            });
        }
        return rows.map(row => ({
                    keys: row.keys,
                    description: row.description
                }));
    }

    Process {
        id: reader
        running: true
        command: ["hyprctl", "-j", "binds"]
        stdout: StdioCollector {
            onStreamFinished: root.rows = root.format(JSON.parse(text))
        }
    }

    Connections {
        target: Hyprland

        function onRawEvent(event: HyprlandEvent): void {
            if (event.name === "configreloaded")
                reader.running = true;
        }
    }
}
