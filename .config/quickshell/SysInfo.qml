pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// System figures for the bar, its tooltips and the dashboard, read from /proc and /sys every 2 s
// (disks every minute)
Singleton {
    id: root

    property real cpu: 0          // 0..1
    property int threads: 0
    property string load: ""      // 1, 5 and 15 min load averages
    property real mem: 0          // 0..1
    property real memUsed: 0      // GiB, total minus available
    property real memTotal: 0     // GiB
    property real swapUsed: 0     // GiB
    property real swapTotal: 0    // GiB
    property string gpuState: ""  // NVIDIA runtime power state: "suspended" (asleep) or "active"
    property var gpu: null        // { load, memUsed, memTotal, power, temp } from nvidia-smi, null asleep
    property real disk: 0         // 0..1, root filesystem
    property var disks: []        // { target, used, size } in bytes, local filesystems
    property real temp: 0         // °C, coretemp package sensor
    property var fans: []         // rpm, Dell SMM fans
    property bool ethernet: false // built-in eno2 or a dock port link up
    property var interfaces: []   // { name, state, ipv4, primary } of every interface up but lo
    property int wifi: -1         // link quality 0..100, -1 without a Wi-Fi link
    property string fanGlob: ""   // dell_smm hwmon fan*_input, found at start

    property var previousCpu: null
    property double gpuQueriedAt: 0

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            stat.reload();
            loadavg.reload();
            meminfo.reload();
            wireless.reload();
            if (coretemp.path !== "")
                coretemp.reload();
            links.running = true;
            if (root.fanGlob !== "")
                fanReader.running = true;
            if (gpuStatus.path !== "")
                gpuStatus.reload();
        }
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: diskReader.running = true
    }

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            // first line: "cpu user nice system idle iowait irq softirq steal ..."
            const lines = text().split("\n");
            const fields = lines[0].trim().split(/\s+/).slice(1).map(Number);
            const idle = fields[3] + fields[4];
            const total = fields.reduce((a, b) => a + b, 0);
            if (root.previousCpu && total > root.previousCpu.total)
                root.cpu = 1 - (idle - root.previousCpu.idle) / (total - root.previousCpu.total);
            root.previousCpu = { idle: idle, total: total };
            root.threads = lines.filter(l => /^cpu\d/.test(l)).length;
        }
    }

    FileView {
        id: loadavg
        path: "/proc/loadavg"
        onLoaded: root.load = text().split(" ").slice(0, 3).join(" · ")
    }

    FileView {
        id: meminfo
        path: "/proc/meminfo"
        onLoaded: {
            const t = text();
            const kib = key => Number(t.match(new RegExp(key + ":\\s+(\\d+)"))[1]);
            const gib = 1024 * 1024;
            root.memTotal = kib("MemTotal") / gib;
            root.memUsed = root.memTotal - kib("MemAvailable") / gib;
            root.mem = root.memUsed / root.memTotal;
            root.swapTotal = kib("SwapTotal") / gib;
            root.swapUsed = root.swapTotal - kib("SwapFree") / gib;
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

    // hwmon numbers change between boots: find the coretemp package sensor, the fans and the
    // NVIDIA GPU (vendor 0x10de, display class 0x03) once
    Process {
        running: true
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do case \"$(cat \"$h/name\")\" in coretemp) echo \"temp $h/temp1_input\" ;; dell_smm) echo \"fans $h/fan*_input\" ;; esac; done; for d in /sys/bus/pci/devices/*; do [ \"$(cat \"$d/vendor\")\" = 0x10de ] && case \"$(cat \"$d/class\")\" in 0x03*) echo \"gpu $d/power/runtime_status\" ;; esac; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                for (const line of text.trim().split("\n")) {
                    const [kind, path] = line.split(" ");
                    if (kind === "temp")
                        coretemp.path = path;
                    else if (kind === "fans")
                        root.fanGlob = path;
                    else if (kind === "gpu")
                        gpuStatus.path = path;
                }
            }
        }
    }

    Process {
        id: fanReader
        command: ["sh", "-c", `cat ${root.fanGlob}`]
        stdout: StdioCollector {
            onStreamFinished: root.fans = text.trim().split("\n").map(Number)
        }
    }

    // "enp57s0u1u4  UP  192.168.1.20/24 fe80::.../64" per interface (DOWN when the cable is out),
    // then the default routes: traffic goes through the one with the lowest metric
    Process {
        id: links
        command: ["sh", "-c", "ip -br address show up; echo ---; ip -4 route show default"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [addresses, routes] = text.split("---\n");
                const defaults = routes.trim().split("\n").filter(line => line !== "").map(line => ({
                            dev: line.match(/ dev (\S+)/)?.[1] ?? "",
                            metric: Number(line.match(/ metric (\d+)/)?.[1] ?? 0)
                        })).sort((a, b) => a.metric - b.metric);
                root.interfaces = addresses.trim().split("\n").map(line => line.trim().split(/\s+/)).filter(f => f[0] !== "lo").map(f => ({
                            name: f[0],
                            state: f[1],
                            ipv4: f.slice(2).find(a => a.includes(".")) ?? "",
                            primary: f[0] === defaults[0]?.dev
                        }));
                root.ethernet = root.interfaces.some(i => i.name.startsWith("en") && i.state === "UP");
            }
        }
    }

    // Every nvidia-smi call wakes the GPU, which then stays awake for about 20 s. While it works,
    // query it at each tick; while it idles, every 30 s only, so that it can go back to sleep.
    FileView {
        id: gpuStatus
        onLoaded: {
            root.gpuState = text().trim();
            if (root.gpuState !== "active") {
                root.gpu = null;
                return;
            }
            const interval = (root.gpu?.load ?? 0) > 0 ? 0 : 30000;
            if (Date.now() - root.gpuQueriedAt >= interval) {
                root.gpuQueriedAt = Date.now();
                gpuQuery.running = true;
            }
        }
    }

    Process {
        id: gpuQuery
        command: ["nvidia-smi", "--query-gpu=utilization.gpu,memory.used,memory.total,power.draw,temperature.gpu", "--format=csv,noheader,nounits"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [load, memUsed, memTotal, power, temp] = text.trim().split(",").map(Number);
                root.gpu = isNaN(load) ? null : { load, memUsed, memTotal, power, temp };
            }
        }
    }

    // "/  74941243392  375327199232": mount point, used and available bytes
    Process {
        id: diskReader
        command: ["df", "--local", "--block-size=1", "--output=target,used,avail", "--exclude-type=tmpfs", "--exclude-type=devtmpfs", "--exclude-type=efivarfs"]
        stdout: StdioCollector {
            onStreamFinished: {
                // Size as df counts it for its Use% column: used + available, without reserved blocks
                root.disks = text.trim().split("\n").slice(1).map(line => line.trim().split(/\s+/)).map(f => ({
                            target: f[0],
                            used: Number(f[1]),
                            size: Number(f[1]) + Number(f[2])
                        }));
                const rootFs = root.disks.find(d => d.target === "/");
                root.disk = rootFs ? rootFs.used / rootFs.size : 0;
            }
        }
    }
}
