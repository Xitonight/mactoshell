pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool shown: false
    property string icon: "volume_up"
    property string label: ""
    property real value: 0
    property real maxValue: 100
    property bool muted: false

    readonly property real progress: {
        if (muted || maxValue <= 0)
            return 0;
        return Math.max(0, Math.min(1, value / maxValue));
    }

    function show(iconName, val, maxVal, labelText, isMuted) {
        const safeMax = (typeof maxVal === "number" && maxVal > 0) ? maxVal : 100;
        const safeVal = (typeof val === "number" && !isNaN(val)) ? Math.max(0, val) : 0;

        root.icon = (typeof iconName === "string" && iconName.length > 0) ? iconName : "tune";
        root.maxValue = safeMax;
        root.value = safeVal;
        root.muted = Boolean(isMuted);
        root.label = (typeof labelText === "string" && labelText.length > 0)
            ? labelText
            : (root.muted ? "Mute" : `${Math.round(safeVal)}%`);
        root.shown = true;
        hideTimer.restart();
    }

    function hide() {
        hideTimer.stop();
        root.shown = false;
    }

    Timer {
        id: hideTimer
        interval: Theme.osdTimeout
        repeat: false
        onTriggered: root.shown = false
    }

    // IPC interface: `mactoshell osd ...` / `qs -p src ipc call osd display ...`
    // Note: named `display` (not `show`) so Quickshell's CLI11 parser never confuses it with `ipc show`.
    IpcHandler {
        target: "osd"

        function display(icon: string, value: real, maxValue: real, label: string, muted: bool): void {
            root.show(icon, value, maxValue, label, muted);
        }

        function hide(): void {
            root.hide();
        }
    }
}
