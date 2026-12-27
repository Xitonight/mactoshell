import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import ".."

// Material Design 3 navigation-style workspace pill bar for Hyprland
// Consistent two-size rule: Active (36x26 pill) vs Inactive (14x14 circle; occupied vs empty by tone)
Rectangle {
    id: root

    required property var screen

    readonly property var monitor: Hyprland.monitorFor(screen)
    readonly property int maxWorkspaces: 9
    readonly property int activeWidth: 36
    readonly property int activeHeight: 26
    readonly property int inactiveSize: 14
    readonly property int itemSpacing: 6
    readonly property int horizontalPad: 12
    // Always holds 5 slots (1 active + 4 inactive) at a constant width with zero jitter
    readonly property int fixedMinWidth: activeWidth + (4 * inactiveSize) + (4 * itemSpacing) + horizontalPad

    implicitWidth: Math.max(fixedMinWidth, row.implicitWidth + horizontalPad)
    implicitHeight: Theme.chipHeight
    radius: Theme.cornerFull
    color: Theme.surfaceContainerHigh

    Behavior on implicitWidth {
        NumberAnimation {
            duration: Theme.animNormal
            easing.type: Easing.OutCubic
        }
    }
    Behavior on color {
        ColorAnimation {
            duration: Theme.animColor
            easing.type: Easing.OutCubic
        }
    }

    function workspaceFor(id) {
        const list = Hyprland.workspaces.values
        for (let i = 0; i < list.length; i++) {
            if (list[i].id === id)
                return list[i]
        }
        return null
    }

    function displayIds() {
        const ids = [1, 2, 3, 4, 5]
        const list = Hyprland.workspaces.values
        for (let i = 0; i < list.length; i++) {
            const ws = list[i]
            if (ws.id > 0 && ws.id <= root.maxWorkspaces && ids.indexOf(ws.id) === -1) {
                ids.push(ws.id)
            }
        }
        ids.sort((a, b) => a - b)
        return ids
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: wheel => {
            if (wheel.angleDelta.y > 0)
                Hyprland.dispatch("workspace e-1")
            else if (wheel.angleDelta.y < 0)
                Hyprland.dispatch("workspace e+1")
        }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: root.itemSpacing

        Repeater {
            model: root.displayIds()

            delegate: Rectangle {
                id: dot
                required property int modelData

                readonly property var ws: root.workspaceFor(modelData)
                readonly property bool isOccupied: ws !== null
                readonly property bool isFocused: ws !== null && ws.focused
                readonly property bool isActiveOnMonitor: ws !== null && ws.active && (root.monitor === null || ws.monitor === root.monitor)
                readonly property bool isUrgent: ws !== null && ws.urgent
                // Strictly one active pill per monitor (never two when focus moves to another monitor)
                readonly property bool isActive: isActiveOnMonitor

                Layout.alignment: Qt.AlignVCenter
                implicitHeight: isActive ? root.activeHeight : root.inactiveSize
                implicitWidth: isActive ? root.activeWidth : root.inactiveSize
                radius: Theme.cornerFull

                color: {
                    if (isUrgent)
                        return Theme.error
                    if (isFocused)
                        return Theme.primary
                    if (isActive)
                        return Theme.secondaryContainer
                    if (isOccupied)
                        return Theme.on_surface_variant
                    return Theme.outlineVariant
                }
                opacity: isActive || isFocused || isUrgent ? 1.0 : (isOccupied ? 0.85 : 0.40)

                Behavior on implicitWidth {
                    NumberAnimation {
                        duration: Theme.animNormal
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on implicitHeight {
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
                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.animFast
                        easing.type: Easing.OutCubic
                    }
                }

                // State layer overlay on hover
                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: dot.isFocused ? Theme.on_primary : Theme.on_surface
                    opacity: area.containsMouse && !dot.isActive ? 0.15 : (area.pressed ? Theme.statePressed : 0)
                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.animFast
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: dot.modelData
                    visible: dot.isActive
                    color: dot.isUrgent ? Theme.on_error : (dot.isFocused ? Theme.on_primary : Theme.on_secondary_container)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLabelMedium
                    font.weight: Font.Bold
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hyprland.dispatch(`workspace ${dot.modelData}`)
                }
            }
        }
    }
}
