import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

// Lightweight nmcli network status chip (compact icon, reveals label on hover)
Rectangle {
    id: root

    property real leftRadius: Theme.chipHeight / 2
    property real rightRadius: Theme.chipHeight / 2

    property string state: "disconnected" // wifi, ethernet, disconnected
    property string connectionName: ""

    readonly property string labelText: {
        if (state === "ethernet")
            return connectionName.length > 0 ? connectionName : "Ethernet"
        if (state === "wifi")
            return connectionName.length > 0 ? connectionName : "Wi-Fi"
        return "Offline"
    }
    readonly property bool expanded: area.containsMouse

    implicitHeight: Theme.chipHeight
    implicitWidth: row.implicitWidth + (expanded ? 22 : 20)
    topLeftRadius: leftRadius
    bottomLeftRadius: leftRadius
    topRightRadius: rightRadius
    bottomRightRadius: rightRadius
    clip: true
    color: state === "disconnected" ? Theme.errorContainer : Theme.surfaceContainerHigh

    Behavior on topLeftRadius {
        NumberAnimation {
            duration: Theme.animFast
            easing.type: Easing.OutCubic
        }
    }
    Behavior on bottomLeftRadius {
        NumberAnimation {
            duration: Theme.animFast
            easing.type: Easing.OutCubic
        }
    }
    Behavior on topRightRadius {
        NumberAnimation {
            duration: Theme.animFast
            easing.type: Easing.OutCubic
        }
    }
    Behavior on bottomRightRadius {
        NumberAnimation {
            duration: Theme.animFast
            easing.type: Easing.OutCubic
        }
    }
    Behavior on implicitWidth {
        NumberAnimation {
            duration: Theme.animNormal
            easing.type: Easing.OutCubic
        }
    }
    Behavior on color {
        ColorAnimation {
            duration: Theme.animFast
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        anchors.fill: parent
        topLeftRadius: root.topLeftRadius
        bottomLeftRadius: root.bottomLeftRadius
        topRightRadius: root.topRightRadius
        bottomRightRadius: root.bottomRightRadius
        color: root.state === "disconnected" ? Theme.on_error_container : Theme.on_surface
        opacity: area.pressed ? Theme.statePressed : (area.containsMouse ? Theme.stateHover : 0)
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.animFast
            }
        }
    }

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
                        if (parts[0] === "ethernet") {
                            foundType = "ethernet"
                            foundName = parts[2]
                            break
                        } else if (parts[0] === "wifi") {
                            foundType = "wifi"
                            foundName = parts[2]
                        }
                    }
                }
                root.state = foundType
                root.connectionName = foundName
            }
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!nmProc.running)
                nmProc.running = true
        }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 5

        Text {
            text: {
                if (root.state === "ethernet")
                    return "lan"
                if (root.state === "wifi")
                    return "wifi"
                return "wifi_off"
            }
            color: root.state === "disconnected" ? Theme.on_error_container : Theme.primary
            font.family: Theme.iconFontFamily
            font.pixelSize: Theme.iconSize
        }

        Text {
            visible: root.expanded
            text: root.labelText
            color: root.state === "disconnected" ? Theme.on_error_container : Theme.on_surface
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLabelMedium
            font.weight: Font.Medium
            elide: Text.ElideRight
            Layout.maximumWidth: 140
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (!nmProc.running)
                nmProc.running = true
        }
    }
}
