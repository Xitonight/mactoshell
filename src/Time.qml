pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property string timeShort: Qt.formatDateTime(clock.date, "HH:mm")
    readonly property string timeLong: Qt.formatDateTime(clock.date, "HH:mm:ss")
    readonly property string dateShort: Qt.formatDateTime(clock.date, "ddd, d MMM")

    // Keep backwards-compatible alias
    readonly property string time: timeShort

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }
}
