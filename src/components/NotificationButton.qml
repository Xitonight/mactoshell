import QtQuick
import QtQuick.Layouts
import ".."

// Compact bell chip for the right side of the solid bar
// Left-click: toggle Notification Center | Right-click: toggle DND
Rectangle {
    id: root

    implicitHeight: Theme.chipHeight
    implicitWidth: row.implicitWidth + 18
    radius: Theme.cornerFull
    color: {
        if (Notifications.panelOpen)
            return Theme.primaryContainer;
        if (Notifications.dnd)
            return Theme.surfaceContainerHigh;
        if (Notifications.unreadCount > 0)
            return Theme.secondaryContainer;
        return Theme.surfaceContainerHigh;
    }
    border.width: 1
    border.color: {
        if (Notifications.panelOpen)
            return Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.45);
        if (Notifications.unreadCount > 0 && !Notifications.dnd)
            return Qt.rgba(Theme.secondary.r, Theme.secondary.g, Theme.secondary.b, 0.40);
        return Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, area.containsMouse ? 0.55 : 0.30);
    }

    Behavior on implicitWidth {
        NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
    }
    Behavior on color {
        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
    }
    Behavior on border.color {
        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: Notifications.panelOpen ? Theme.on_primary_container : Theme.on_surface
        opacity: area.pressed ? Theme.statePressed : (area.containsMouse ? Theme.stateHover : 0)
        Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 5

        Text {
            text: Notifications.dnd ? "notifications_off" : "notifications"
            color: {
                if (Notifications.panelOpen)
                    return Theme.on_primary_container;
                if (Notifications.dnd)
                    return Theme.outline;
                if (Notifications.unreadCount > 0)
                    return Theme.on_secondary_container;
                return Theme.primary;
            }
            font.family: Theme.iconFontFamily
            font.pixelSize: Theme.iconSize
        }

        Text {
            visible: Notifications.unreadCount > 0
            text: Notifications.unreadCount > 99 ? "99+" : `${Notifications.unreadCount}`
            color: Notifications.panelOpen ? Theme.on_primary_container : Theme.on_secondary_container
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLabelMedium
            font.weight: Font.DemiBold
            font.features: ({ "tnum": 1 })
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
                Notifications.togglePanel();
            else if (mouse.button === Qt.RightButton)
                Notifications.toggleDnd();
        }
    }
}
