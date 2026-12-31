import QtQuick
import QtQuick.Layouts
import ".."

// Compact bell chip for the right side of the solid bar
// Left-click: toggle Notification Center | Right-click: toggle DND
Rectangle {
    id: root

    property real leftRadius: Theme.chipHeight / 2
    property real rightRadius: Theme.chipHeight / 2

    property bool initialized: false
    property real iconScale: 1.0
    property real iconRotation: 0

    Component.onCompleted: initialized = true

    Connections {
        target: Notifications
        function onDndChanged() {
            if (!root.initialized)
                return
            dndMutedAnim.stop()
            bellRingAnim.stop()
            if (Notifications.dnd)
                dndMutedAnim.start()
            else
                bellRingAnim.start()
        }
    }

    // Subtle muted dip + tilt when DND turns on
    ParallelAnimation {
        id: dndMutedAnim
        SequentialAnimation {
            NumberAnimation {
                target: root
                property: "iconScale"
                to: 0.94
                duration: 60
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: root
                property: "iconScale"
                to: 1.0
                duration: 130
                easing.type: Easing.OutCubic
            }
        }
        SequentialAnimation {
            NumberAnimation {
                target: root
                property: "iconRotation"
                to: -4
                duration: 60
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: root
                property: "iconRotation"
                to: 0
                duration: 130
                easing.type: Easing.OutCubic
            }
        }
    }

    // Subtle bell sway + scale pop when DND turns off
    ParallelAnimation {
        id: bellRingAnim
        SequentialAnimation {
            NumberAnimation {
                target: root
                property: "iconScale"
                to: 0.94
                duration: 55
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: root
                property: "iconScale"
                to: 1.0
                duration: 130
                easing.type: Easing.OutCubic
            }
        }
        SequentialAnimation {
            NumberAnimation {
                target: root
                property: "iconRotation"
                to: 5
                duration: 60
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: root
                property: "iconRotation"
                to: -3
                duration: 75
                easing.type: Easing.InOutCubic
            }
            NumberAnimation {
                target: root
                property: "iconRotation"
                to: 0
                duration: 85
                easing.type: Easing.OutCubic
            }
        }
    }

    implicitHeight: Theme.chipHeight
    implicitWidth: row.implicitWidth + 20
    topLeftRadius: leftRadius
    bottomLeftRadius: leftRadius
    topRightRadius: rightRadius
    bottomRightRadius: rightRadius
    color: {
        if (Notifications.panelOpen)
            return Theme.primaryContainer
        if (Notifications.dnd)
            return Theme.surfaceContainerHigh
        if (Notifications.unreadCount > 0)
            return Theme.secondaryContainer
        return Theme.surfaceContainerHigh
    }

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
        color: Notifications.panelOpen ? Theme.on_primary_container : Theme.on_surface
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
            id: bellIcon
            text: Notifications.dnd ? "notifications_off" : "notifications"
            color: {
                if (Notifications.panelOpen)
                    return Theme.on_primary_container
                if (Notifications.dnd)
                    return Theme.outline
                if (Notifications.unreadCount > 0)
                    return Theme.on_secondary_container
                return Theme.primary
            }
            font.family: Theme.iconFontFamily
            font.pixelSize: Theme.iconSize
            transformOrigin: Item.Top
            scale: root.iconScale
            rotation: root.iconRotation

            Behavior on color {
                ColorAnimation {
                    duration: Theme.animFast
                    easing.type: Easing.OutCubic
                }
            }
        }

        Text {
            visible: Notifications.unreadCount > 0
            text: Notifications.unreadCount > 99 ? "99+" : `${Notifications.unreadCount}`
            color: Notifications.panelOpen ? Theme.on_primary_container : Theme.on_secondary_container
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLabelMedium
            font.weight: Font.DemiBold
            font.features: ({
                    "tnum": 1
                })
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                Notifications.togglePanel()
            else if (mouse.button === Qt.RightButton)
                Notifications.toggleDnd()
        }
    }
}
