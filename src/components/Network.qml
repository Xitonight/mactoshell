import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

// Lightweight nmcli network status chip
Rectangle {
    id: root

    property string state: "disconnected" // wifi, ethernet, disconnected
    property string connectionName: ""

    implicitHeight: Theme.chipHeight
    implicitWidth: row.implicitWidth + 16
    radius: Theme.cornerFull
    color: state === "disconnected" ? Theme.errorContainer : Theme.surfaceContainerHigh

    Behavior on color {
        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
    }

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: root.state === "disconnected" ? Theme.on_error_container : Theme.on_surface
        opacity: area.pressed ? Theme.statePressed : (area.containsMouse ? Theme.stateHover : 0)
        Behavior on opacity {
            NumberAnimation { duration: Theme.animFast }
        }
    }

    Process {
        id: nmProc
        command: ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "device"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n");
                let foundType = "disconnected";
                let foundName = "";
                for (const line of lines) {
                    const parts = line.split(":");
                    if (parts.length >= 3 && parts[1] === "connected") {
                        if (parts[0] === "ethernet") {
                            foundType = "ethernet";
                            foundName = parts[2];
                            break;
                        } else if (parts[0] === "wifi") {
                            foundType = "wifi";
                            foundName = parts[2];
                        }
                    }
                }
                root.state = foundType;
                root.connectionName = foundName;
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
                nmProc.running = true;
        }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 5

        Text {
            text: {
                if (root.state === "ethernet")
                    return "lan";
                if (root.state === "wifi")
                    return "wifi";
                return "wifi_off";
            }
            color: root.state === "disconnected" ? Theme.on_error_container : Theme.primary
            font.family: Theme.iconFontFamily
            font.pixelSize: Theme.iconSize
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (!nmProc.running)
                nmProc.running = true;
        }
    }
}
