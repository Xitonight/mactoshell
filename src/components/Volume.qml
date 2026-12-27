import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import ".."

// Material Design 3 PipeWire volume chip (click to mute, scroll to adjust)
Rectangle {
    id: root

    property real leftRadius: Theme.chipHeight / 2
    property real rightRadius: Theme.chipHeight / 2

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool ready: sink !== null && sink.audio !== null
    readonly property bool muted: ready ? sink.audio.muted : false
    readonly property real volume: ready ? sink.audio.volume : 0
    readonly property real level: muted ? 0 : Math.max(0, Math.min(1, volume))
    readonly property int percent: Math.round(volume * 100)

    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

    TextMetrics {
        id: percentMetrics
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLabelMedium
        font.weight: Font.Medium
        text: "100%"
    }

    TextMetrics {
        id: muteMetrics
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLabelMedium
        font.weight: Font.Medium
        text: "Mute"
    }

    readonly property real labelWidth: Math.ceil(Math.max(percentMetrics.advanceWidth, muteMetrics.advanceWidth))

    implicitHeight: Theme.chipHeight
    implicitWidth: Theme.iconSize + 5 + labelWidth + 28
    topLeftRadius: leftRadius
    bottomLeftRadius: leftRadius
    topRightRadius: rightRadius
    bottomRightRadius: rightRadius
    color: muted ? Theme.errorContainer : Theme.surfaceContainerHigh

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
    Behavior on color {
        ColorAnimation {
            duration: Theme.animFast
            easing.type: Easing.OutCubic
        }
    }

    // M3 State Layer
    Rectangle {
        anchors.fill: parent
        topLeftRadius: root.topLeftRadius
        bottomLeftRadius: root.bottomLeftRadius
        topRightRadius: root.topRightRadius
        bottomRightRadius: root.bottomRightRadius
        color: root.muted ? Theme.on_error_container : Theme.on_surface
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
        anchors.verticalCenterOffset: root.muted ? 0 : -1.5
        spacing: 5

        Text {
            text: {
                if (root.muted || root.percent === 0)
                    return "volume_off"
                if (root.percent < 33)
                    return "volume_mute"
                if (root.percent < 66)
                    return "volume_down"
                return "volume_up"
            }
            color: root.muted ? Theme.on_error_container : Theme.primary
            font.family: Theme.iconFontFamily
            font.pixelSize: Theme.iconSize
        }

        Text {
            Layout.preferredWidth: root.labelWidth
            horizontalAlignment: root.muted ? Text.AlignHCenter : Text.AlignRight
            text: root.muted ? "Mute" : `${root.percent}%`
            color: root.muted ? Theme.on_error_container : Theme.on_surface
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLabelMedium
            font.weight: Font.Medium
            font.features: ({
                    "tnum": 1
                })
        }
    }

    // Clean M3 micro-progress bar along bottom edge (echoes OSD slider without clipping text)
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 16
        anchors.rightMargin: 10
        anchors.bottomMargin: 4
        height: 3
        radius: Theme.cornerFull
        color: Qt.rgba(Theme.secondaryContainer.r, Theme.secondaryContainer.g, Theme.secondaryContainer.b, 0.9)
        visible: !root.muted

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: parent.width * root.level
            radius: Theme.cornerFull
            color: Theme.primary

            Behavior on width {
                NumberAnimation {
                    duration: Theme.animFast
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (root.ready)
                root.sink.audio.muted = !root.sink.audio.muted
        }
        onWheel: wheel => {
            if (!root.ready)
                return
            const delta = wheel.angleDelta.y > 0 ? 0.05 : -0.05
            root.sink.audio.volume = Math.max(0, Math.min(1.5, root.sink.audio.volume + delta))
        }
    }
}
