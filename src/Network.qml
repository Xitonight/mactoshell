pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string state: "disconnected" // wifi, ethernet, disconnected
    property string connectionName: ""

    readonly property string labelText: {
        if (state === "ethernet")
            return connectionName.length > 0 ? connectionName : "Ethernet"
        if (state === "wifi")
            return connectionName.length > 0 ? connectionName : "Wi-Fi"
        return "Offline"
    }

    function refresh() {
        if (!nmProc.running)
            nmProc.running = true
    }

    Component.onCompleted: root.refresh()

    Process {
        id: nmProc
        command: ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "device"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n")
                let foundType = "disconnected"
                let foundName = ""
                for (const line of lines) {
                    const parts = line.split(":")
                    if (parts.length >= 3 && parts[1] === "connected") {
                        const connName = parts.slice(2).join(":")
                        if (parts[0] === "ethernet") {
                            foundType = "ethernet"
                            foundName = connName
                            break
                        } else if (parts[0] === "wifi") {
                            foundType = "wifi"
                            foundName = connName
                        }
                    }
                }
                root.state = foundType
                root.connectionName = foundName
            }
        }
    }

    // Event-driven NetworkManager listener (0% CPU while idle, no polling)
    Process {
        id: monitorProc
        command: ["nmcli", "monitor"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                if (line.trim().length > 0)
                    refreshDebounce.restart()
            }
        }
        onExited: restartTimer.restart()
    }

    // Collapse bursts of nmcli monitor lines during connect/disconnect into one query
    Timer {
        id: refreshDebounce
        interval: 200
        repeat: false
        onTriggered: root.refresh()
    }

    // Backoff restart if nmcli monitor exits (e.g., NetworkManager restart)
    Timer {
        id: restartTimer
        interval: 10000
        repeat: false
        onTriggered: {
            if (!monitorProc.running)
                monitorProc.running = true
            root.refresh()
        }
    }
}
