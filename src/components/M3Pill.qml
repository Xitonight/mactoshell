import QtQuick
import ".."

// Reusable Material Design 3 tonal surface container with optional interactive state layer
Rectangle {
    id: root

    property color containerColor: Theme.surfaceContainer
    property color borderColor: Theme.outlineVariant
    property real borderOpacity: Theme.borderAlpha
    property int horizontalPadding: Theme.pillPaddingX
    property bool interactive: false
    property bool pressed: false
    property bool hovered: false
    property color stateColor: Theme.on_surface

    default property alias content: contentHolder.data

    implicitHeight: Theme.barHeight
    implicitWidth: contentHolder.implicitWidth + horizontalPadding * 2
    radius: Theme.cornerFull
    color: containerColor

    border.width: 1
    border.color: Qt.rgba(borderColor.r, borderColor.g, borderColor.b, borderOpacity)

    Behavior on implicitWidth {
        NumberAnimation {
            duration: Theme.animNormal
            easing.type: Easing.OutCubic
        }
    }

    // M3 State Layer (hover 8% / pressed 12%)
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        visible: root.interactive
        color: root.stateColor
        opacity: root.pressed ? Theme.statePressed : (root.hovered ? Theme.stateHover : 0)

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.animFast
                easing.type: Easing.OutCubic
            }
        }
    }

    Item {
        id: contentHolder
        anchors.centerIn: parent
        implicitWidth: childrenRect.width
        implicitHeight: childrenRect.height
    }
}
