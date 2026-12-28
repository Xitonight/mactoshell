import QtQuick
import QtQuick.Layouts
import ".."

// Event-driven network status chip backed by the Network singleton (hover reveals label)
Rectangle {
    id: root

    property real leftRadius: Theme.chipHeight / 2
    property real rightRadius: Theme.chipHeight / 2

    readonly property bool expanded: area.containsMouse

    implicitHeight: Theme.chipHeight
    implicitWidth: row.implicitWidth + (expanded ? 22 : 20)
    topLeftRadius: leftRadius
    bottomLeftRadius: leftRadius
    topRightRadius: rightRadius
    bottomRightRadius: rightRadius
    clip: true
    color: Network.state === "disconnected" ? Theme.errorContainer : Theme.surfaceContainerHigh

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
        color: Network.state === "disconnected" ? Theme.on_error_container : Theme.on_surface
        opacity: area.pressed ? Theme.statePressed : (area.containsMouse ? Theme.stateHover : 0)
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.animFast
            }
        }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 5

        Text {
            text: {
                if (Network.state === "ethernet")
                    return "lan"
                if (Network.state === "wifi")
                    return "wifi"
                return "wifi_off"
            }
            color: Network.state === "disconnected" ? Theme.on_error_container : Theme.primary
            font.family: Theme.iconFontFamily
            font.pixelSize: Theme.iconSize
        }

        Text {
            visible: root.expanded
            text: Network.labelText
            color: Network.state === "disconnected" ? Theme.on_error_container : Theme.on_surface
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
        onClicked: Network.refresh()
    }
}
