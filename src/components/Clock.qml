import QtQuick
import QtQuick.Layouts
import ".."

// Pixel-inspired clock & date pill with accented hour and tabular numerals
Rectangle {
    id: root

    property bool showSeconds: false

    onShowSecondsChanged: {
        if (showSeconds)
            Time.watchSeconds()
        else
            Time.unwatchSeconds()
    }

    Component.onDestruction: {
        if (showSeconds)
            Time.unwatchSeconds()
    }

    implicitHeight: Theme.chipHeight
    implicitWidth: row.implicitWidth + 28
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

    // M3 State Layer
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: Theme.on_surface
        opacity: mouse.pressed ? Theme.statePressed : (mouse.containsMouse ? Theme.stateHover : 0)
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.animFast
                easing.type: Easing.OutCubic
            }
        }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 10

        Row {
            id: timeRow
            Layout.alignment: Qt.AlignVCenter
            spacing: 1

            Text {
                text: Time.hours
                color: Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeTitleSmall
                font.weight: Font.Bold
                font.features: ({
                        "tnum": 1
                    })
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: ":"
                color: Theme.outline
                opacity: 0.75
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeTitleSmall
                font.weight: Font.Medium
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: -1
            }

            Text {
                text: Time.minutes
                color: Theme.on_surface
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeTitleSmall
                font.weight: Font.DemiBold
                font.features: ({
                        "tnum": 1
                    })
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                visible: root.showSeconds
                text: ":"
                color: Theme.outline
                opacity: 0.6
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeLabelMedium
                font.weight: Font.Normal
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: -1
            }

            Text {
                visible: root.showSeconds
                text: Time.seconds
                color: Theme.on_surface_variant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeLabelMedium
                font.weight: Font.Medium
                font.features: ({
                        "tnum": 1
                    })
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 0.5
            }
        }

        Rectangle {
            width: 3
            height: 3
            radius: Theme.cornerFull
            color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55)
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            text: Time.dateShort
            color: Theme.on_surface_variant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLabelLarge
            font.weight: Font.Medium
            Layout.alignment: Qt.AlignVCenter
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
