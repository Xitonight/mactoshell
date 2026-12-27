import QtQuick
import Quickshell
import Quickshell.Hyprland
import ".."

// Material Design 3 Expressive connected button group workspace indicator for Hyprland
// Occupied inactive segments link together with tight inner corners and rounded outer caps;
// active and urgent workspaces morph into full pill capsules.
Rectangle {
    id: root

    required property var screen

    readonly property var monitor: Hyprland.monitorFor(screen)
    readonly property int maxWorkspaces: 9
    readonly property var ids: computeDisplayIds()

    implicitWidth: row.implicitWidth + (Theme.wsTrackPad * 2)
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

    function isClusterMember(id) {
        const ws = workspaceFor(id)
        if (ws === null)
            return false
        const activeOnMon = ws.active && (root.monitor === null || ws.monitor === root.monitor)
        return !activeOnMon && !ws.urgent
    }

    function computeDisplayIds() {
        const result = [1, 2, 3, 4, 5]
        const list = Hyprland.workspaces.values
        for (let i = 0; i < list.length; i++) {
            const ws = list[i]
            if (ws.id > 0 && ws.id <= root.maxWorkspaces && result.indexOf(ws.id) === -1)
                result.push(ws.id)
        }
        result.sort((a, b) => a - b)
        return result
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: wheel => {
            if (wheel.angleDelta.y > 0)
                Hyprland.dispatch("hl.dsp.focus({ workspace = 'e-1' })")
            else if (wheel.angleDelta.y < 0)
                Hyprland.dispatch("hl.dsp.focus({ workspace = 'e+1' })")
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.wsGap

        Repeater {
            model: root.ids

            delegate: Rectangle {
                id: segment
                required property int modelData
                required property int index

                readonly property var ws: root.workspaceFor(modelData)
                readonly property bool isOccupied: ws !== null
                readonly property bool isFocused: ws !== null && ws.focused
                // Strictly one active pill per monitor (never two when focus moves to another monitor)
                readonly property bool isActive: ws !== null && ws.active && (root.monitor === null || ws.monitor === root.monitor)
                readonly property bool isUrgent: ws !== null && ws.urgent
                readonly property bool isCluster: isOccupied && !isActive && !isUrgent

                readonly property bool prevIsCluster: isCluster && index > 0 && root.isClusterMember(root.ids[index - 1])
                readonly property bool nextIsCluster: isCluster && index < root.ids.length - 1 && root.isClusterMember(root.ids[index + 1])

                readonly property real leftRadius: prevIsCluster ? Theme.wsInnerRadius : Theme.wsOuterRadius
                readonly property real rightRadius: nextIsCluster ? Theme.wsInnerRadius : Theme.wsOuterRadius

                readonly property color contentColor: {
                    if (isUrgent)
                        return Theme.on_error
                    if (isFocused)
                        return Theme.on_primary
                    if (isActive)
                        return Theme.on_primary_container
                    if (isOccupied)
                        return Theme.on_secondary_container
                    return Theme.on_surface_variant
                }

                anchors.verticalCenter: parent.verticalCenter
                height: Theme.wsHeight
                width: {
                    if (isActive)
                        return Math.max(Theme.wsActiveMinWidth, contentRow.implicitWidth + 18)
                    if (isUrgent)
                        return Math.max(Theme.wsOccupiedMinWidth, contentRow.implicitWidth + 14)
                    if (isOccupied)
                        return Math.max(Theme.wsOccupiedMinWidth, contentRow.implicitWidth + 12)
                    return Theme.wsEmptyWidth
                }

                topLeftRadius: leftRadius
                bottomLeftRadius: leftRadius
                topRightRadius: rightRadius
                bottomRightRadius: rightRadius

                color: {
                    if (isUrgent)
                        return Theme.error
                    if (isFocused)
                        return Theme.primary
                    if (isActive)
                        return Theme.primaryContainer
                    if (isOccupied)
                        return Theme.secondaryContainer
                    return "transparent"
                }

                Behavior on width {
                    NumberAnimation {
                        duration: Theme.wsAnimDuration
                        easing.type: Easing.OutBack
                        easing.overshoot: 1.15
                    }
                }
                Behavior on topLeftRadius {
                    NumberAnimation {
                        duration: Theme.wsAnimDuration
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on bottomLeftRadius {
                    NumberAnimation {
                        duration: Theme.wsAnimDuration
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on topRightRadius {
                    NumberAnimation {
                        duration: Theme.wsAnimDuration
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on bottomRightRadius {
                    NumberAnimation {
                        duration: Theme.wsAnimDuration
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on color {
                    ColorAnimation {
                        duration: Theme.animFast
                        easing.type: Easing.OutCubic
                    }
                }

                // M3 state layer + subtle hover border highlight
                Rectangle {
                    anchors.fill: parent
                    topLeftRadius: segment.topLeftRadius
                    bottomLeftRadius: segment.bottomLeftRadius
                    topRightRadius: segment.topRightRadius
                    bottomRightRadius: segment.bottomRightRadius
                    color: segment.isFocused ? Theme.on_primary : Theme.on_surface
                    opacity: area.pressed ? Theme.statePressed : (area.containsMouse ? Theme.stateHover : 0)
                    border.width: area.containsMouse && !segment.isActive ? 1 : 0
                    border.color: segment.isUrgent ? Theme.on_error : (segment.isOccupied ? Theme.primary : Theme.outline)

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.animFast
                        }
                    }
                }

                // Subtle dot for empty unoccupied workspaces (replaced by number on hover)
                Rectangle {
                    anchors.centerIn: parent
                    width: Theme.wsEmptyDotSize
                    height: Theme.wsEmptyDotSize
                    radius: Theme.cornerFull
                    color: Theme.outlineVariant
                    opacity: 0.65
                    visible: !segment.isActive && !segment.isOccupied && !segment.isUrgent && !area.containsMouse
                }

                // Leading check icon (active non-urgent) + workspace number
                Row {
                    id: contentRow
                    anchors.centerIn: parent
                    spacing: 3
                    visible: segment.isActive || segment.isOccupied || segment.isUrgent || area.containsMouse

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: segment.isActive && !segment.isUrgent
                        text: "check"
                        color: segment.contentColor
                        font.family: Theme.iconFontFamily
                        font.pixelSize: 15
                        font.weight: Font.Medium
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: segment.modelData
                        color: segment.contentColor
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLabelMedium
                        font.weight: segment.isActive || segment.isUrgent ? Font.Bold : Font.Medium
                        font.features: ({
                                "tnum": 1
                            })
                    }
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    anchors.margins: -2
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = tostring(${segment.modelData}) })`)
                }
            }
        }
    }
}
