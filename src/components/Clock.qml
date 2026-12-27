import QtQuick
import QtQuick.Layouts
import ".."

// Minimal clock & date sitting seamlessly inside the solid bar
Rectangle {
    id: root

    property bool showSeconds: false

    implicitHeight: Theme.chipHeight
    implicitWidth: row.implicitWidth + 20
    radius: Theme.cornerFull
    color: Qt.rgba(Theme.on_surface.r, Theme.on_surface.g, Theme.on_surface.b,
        mouse.pressed ? Theme.statePressed : (mouse.containsMouse ? Theme.stateHover : 0))

    Behavior on color {
        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 8

        Text {
            text: root.showSeconds ? Time.timeLong : Time.timeShort
            color: Theme.on_surface
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeTitleSmall
            font.weight: Font.DemiBold
        }

        Rectangle {
            width: 3
            height: 3
            radius: Theme.cornerFull
            color: Theme.outline
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            text: Time.dateShort
            color: Theme.on_surface_variant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLabelLarge
            font.weight: Font.Medium
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.showSeconds = !root.showSeconds
    }
}
