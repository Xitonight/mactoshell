pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Singleton {
    id: root

    // Runtime overlay state
    property bool shown: false
    property bool confirming: false   // Plays crisp capture animation before clearing the buffer
    property bool clearing: false     // Commits an empty transparent frame before unmapping on confirm
    property bool instantHide: false  // Skip fade-out on confirm so grim/gsr never captures the overlay
    property string mode: "region"    // "region" | "window" | "screen"
    property string resultPath: ""    // FIFO path provided by `mactoshell region`
    property string pendingPayload: ""
    property var clients: []          // Cached visible Hyprland client geometries
    property real initialCursorX: -1
    property real initialCursorY: -1
    property int cursorSerial: 0      // Increments when initial cursor pos is fetched on open

    // Modes metadata shared by the M3 connected button group
    readonly property var modes: [
        {
            id: "region",
            label: "Region",
            key: "R",
            icon: "crop"
        },
        {
            id: "window",
            label: "Window",
            key: "W",
            icon: "web_asset"
        },
        {
            id: "screen",
            label: "Screen",
            key: "S",
            icon: "desktop_windows"
        }
    ]

    function normalizeMode(rawMode) {
        const m = String(rawMode || "region").trim().toLowerCase()
        if (m === "w" || m === "window" || m === "win")
            return "window"
        if (m === "s" || m === "screen" || m === "output" || m === "monitor")
            return "screen"
        return "region"
    }

    function setMode(rawMode) {
        const next = normalizeMode(rawMode)
        if (root.mode !== next)
            root.mode = next
    }

    function cycleMode(delta) {
        const order = ["region", "window", "screen"]
        const idx = order.indexOf(root.mode)
        const base = idx >= 0 ? idx : 0
        const next = (base + delta + order.length) % order.length
        root.mode = order[next]
    }

    function refreshClients() {
        if (!clientsProc.running)
            clientsProc.running = true
    }

    function refreshCursorPos() {
        if (!cursorProc.running)
            cursorProc.running = true
    }

    function writeResult(payload) {
        const target = root.resultPath
        root.resultPath = ""
        if (!target || target.length === 0)
            return
        writerProc.command = ["sh", "-c", 'printf "%s\\n" "$1" > "$2"', "--", payload, target]
        writerProc.running = true
    }

    function open(path, initialMode) {
        // Cancel any previous pending waiter cleanly before starting a new pick
        confirmAnimTimer.stop()
        clearTimer.stop()
        root.pendingPayload = ""
        if (root.resultPath.length > 0 && root.resultPath !== path)
            root.writeResult("CANCEL")

        root.confirming = false
        root.clearing = false
        root.instantHide = false
        root.resultPath = path ? String(path) : ""
        root.mode = normalizeMode(initialMode)
        root.refreshClients()
        root.refreshCursorPos()
        root.shown = true
    }

    function cancel() {
        if (!root.shown && root.resultPath.length === 0)
            return
        confirmAnimTimer.stop()
        clearTimer.stop()
        root.pendingPayload = ""
        root.confirming = false
        root.clearing = false
        root.instantHide = false
        root.shown = false
        root.writeResult("CANCEL")
    }

    function confirm(x, y, width, height) {
        if (root.confirming || root.clearing)
            return
        const rx = Math.round(x)
        const ry = Math.round(y)
        const rw = Math.round(width)
        const rh = Math.round(height)
        if (rw <= 0 || rh <= 0) {
            root.cancel()
            return
        }
        // Step 1: Play a short confirm animation while keeping the overlay mapped.
        // Step 2 (confirmAnimTimer): Hide scene content for ~3 frames so Qt commits a
        // pure transparent buffer (preventing Hyprland's layersOut snapshot artifacts).
        // Step 3 (clearTimer): Unmap surface and unblock grim / gpu-screen-recorder.
        root.instantHide = true
        root.confirming = true
        root.pendingPayload = `${rx},${ry} ${rw}x${rh}`
        confirmAnimTimer.restart()
    }

    function confirmScreen(screenObj) {
        if (!screenObj) {
            root.cancel()
            return
        }
        root.confirm(screenObj.x, screenObj.y, screenObj.width, screenObj.height)
    }

    function parseClients(jsonText) {
        if (!jsonText || jsonText.trim().length === 0) {
            root.clients = []
            return
        }
        try {
            const raw = JSON.parse(jsonText)
            if (!Array.isArray(raw)) {
                root.clients = []
                return
            }

            // Collect currently visible workspace IDs across all monitors
            const visibleWorkspaces = {}
            const monitors = Hyprland.monitors.values
            for (let i = 0; i < monitors.length; i++) {
                const mon = monitors[i]
                if (mon && mon.activeWorkspace)
                    visibleWorkspaces[mon.activeWorkspace.id] = true
            }

            const result = []
            for (let i = 0; i < raw.length; i++) {
                const c = raw[i]
                if (!c || c.mapped === false || c.hidden === true)
                    continue
                if (!Array.isArray(c.at) || !Array.isArray(c.size))
                    continue
                const wsId = c.workspace ? c.workspace.id : -1
                if (Object.keys(visibleWorkspaces).length > 0 && !visibleWorkspaces[wsId])
                    continue
                const w = Number(c.size[0])
                const h = Number(c.size[1])
                if (w < 4 || h < 4)
                    continue
                result.push({
                    x: Number(c.at[0]),
                    y: Number(c.at[1]),
                    width: w,
                    height: h,
                    floating: c.floating === true,
                    focusHistoryID: typeof c.focusHistoryID === "number" ? c.focusHistoryID : 9999,
                    title: typeof c.title === "string" ? c.title : "",
                    className: typeof c["class"] === "string" ? c["class"] : ""
                })
            }

            // Topmost first: floating windows above tiled, then most recently focused
            result.sort((a, b) => {
                if (a.floating !== b.floating)
                    return a.floating ? -1 : 1
                return a.focusHistoryID - b.focusHistoryID
            })

            root.clients = result
        } catch (err) {
            console.warn("RegionSelector: failed to parse hyprctl clients:", err)
            root.clients = []
        }
    }

    function windowAt(globalX, globalY) {
        const list = root.clients
        for (let i = 0; i < list.length; i++) {
            const c = list[i]
            if (globalX >= c.x && globalX <= c.x + c.width && globalY >= c.y && globalY <= c.y + c.height)
                return c
        }
        return null
    }

    function handleKeyEvent(event) {
        if (!root.shown)
            return
        const key = event.key
        if (key === Qt.Key_Escape) {
            event.accepted = true
            root.cancel()
        } else if (key === Qt.Key_R) {
            event.accepted = true
            root.setMode("region")
        } else if (key === Qt.Key_W) {
            event.accepted = true
            root.setMode("window")
        } else if (key === Qt.Key_S) {
            event.accepted = true
            root.setMode("screen")
        } else if (key === Qt.Key_Tab) {
            event.accepted = true
            root.cycleMode((event.modifiers & Qt.ShiftModifier) ? -1 : 1)
        } else if (key === Qt.Key_Backtab) {
            event.accepted = true
            root.cycleMode(-1)
        } else if (key === Qt.Key_Return || key === Qt.Key_Enter || key === Qt.Key_Space) {
            if (root.mode === "screen") {
                const mon = Hyprland.focusedMonitor
                if (mon) {
                    event.accepted = true
                    const screens = Quickshell.screens
                    for (let i = 0; i < screens.length; i++) {
                        if (screens[i].name === mon.name) {
                            root.confirmScreen(screens[i])
                            return
                        }
                    }
                }
            }
        }
    }

    Process {
        id: clientsProc
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: root.parseClients(text)
        }
    }

    Process {
        id: cursorProc
        command: ["hyprctl", "cursorpos", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text || text.trim().length === 0)
                    return
                try {
                    const pos = JSON.parse(text)
                    if (typeof pos.x === "number" && typeof pos.y === "number") {
                        root.initialCursorX = pos.x
                        root.initialCursorY = pos.y
                        root.cursorSerial += 1
                    }
                } catch (err) {
                    console.warn("RegionSelector: failed to parse hyprctl cursorpos:", err)
                }
            }
        }
    }

    Timer {
        id: confirmAnimTimer
        interval: Theme.regionConfirmDuration
        repeat: false
        onTriggered: {
            root.confirming = false
            root.clearing = true
            clearTimer.restart()
        }
    }

    Timer {
        id: clearTimer
        interval: 50
        repeat: false
        onTriggered: {
            // Now that a transparent buffer has been committed, unmap the surface
            // and unblock grim / gpu-screen-recorder.
            const payload = root.pendingPayload
            root.pendingPayload = ""
            root.shown = false
            root.clearing = false
            if (payload.length > 0)
                root.writeResult(payload)
        }
    }

    Process {
        id: writerProc
        running: false
    }

    IpcHandler {
        target: "region"
        function pick(resultPath: string, mode: string): void {
            root.open(resultPath, mode)
        }
        function toggle(mode: string): void {
            if (root.shown)
                root.cancel()
            else
                root.open("", mode)
        }
        function setMode(mode: string): void {
            root.setMode(mode)
        }
        function cancel(): void {
            root.cancel()
        }
    }
}
