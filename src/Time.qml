pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property string hours: Qt.formatDateTime(clock.date, "HH")
    readonly property string minutes: Qt.formatDateTime(clock.date, "mm")
    readonly property string seconds: Qt.formatDateTime(clock.date, "ss")
    readonly property string timeShort: Qt.formatDateTime(clock.date, "HH:mm")
    readonly property string timeLong: Qt.formatDateTime(clock.date, "HH:mm:ss")
    readonly property string dateShort: Qt.formatDateTime(clock.date, "ddd, d MMM")
    readonly property string dateLock: Qt.formatDateTime(clock.date, "ddd, MMM d")

    // Keep backwards-compatible alias
    readonly property string time: timeShort

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }
}
