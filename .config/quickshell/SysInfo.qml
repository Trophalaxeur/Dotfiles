pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// System figures for the bar and the dashboard, read from /proc and /sys every 2 s
Singleton {
    id: root

    property real cpu: 0          // 0..1
    property real mem: 0          // 0..1
    property real temp: 0         // °C, coretemp package sensor
    property bool ethernet: false // built-in eno2 or dock enp57s0u2u4 link up
    property int wifi: -1         // link quality 0..100, -1 without a Wi-Fi link

    property var previousCpu: null

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            stat.reload();
            meminfo.reload();
            wireless.reload();
            if (coretemp.path !== "")
                coretemp.reload();
            links.running = true;
        }
    }

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            // first line: "cpu user nice system idle iowait irq softirq steal ..."
            const fields = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
            const idle = fields[3] + fields[4];
            const total = fields.reduce((a, b) => a + b, 0);
            if (root.previousCpu && total > root.previousCpu.total)
                root.cpu = 1 - (idle - root.previousCpu.idle) / (total - root.previousCpu.total);
            root.previousCpu = { idle: idle, total: total };
        }
    }

    FileView {
        id: meminfo
        path: "/proc/meminfo"
        onLoaded: {
            const t = text();
            const total = Number(t.match(/MemTotal:\s+(\d+)/)[1]);
            const available = Number(t.match(/MemAvailable:\s+(\d+)/)[1]);
            root.mem = 1 - available / total;
        }
    }

    FileView {
        id: wireless
        path: "/proc/net/wireless"
        onLoaded: {
            // "wlan0: 0000   64.  -46. ..." : link quality, out of 70
            const m = text().match(/wlan0:\s+\d+\s+(\d+)\./);
            root.wifi = m ? Math.min(100, Math.round(Number(m[1]) / 70 * 100)) : -1;
        }
    }

    FileView {
        id: coretemp
        onLoaded: root.temp = Number(text()) / 1000
    }

    // hwmon numbers change between boots: find the coretemp package sensor once
    Process {
        running: true
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do [ \"$(cat \"$h/name\")\" = coretemp ] && echo \"$h/temp1_input\" && break; done"]
        stdout: StdioCollector {
            onStreamFinished: coretemp.path = text.trim()
        }
    }

    Process {
        id: links
        command: ["sh", "-c", "cat /sys/class/net/en*/operstate 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: root.ethernet = /\bup\b/.test(text)
        }
    }
}
