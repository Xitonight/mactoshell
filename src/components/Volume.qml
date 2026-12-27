import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import ".."

// Material Design 3 PipeWire volume chip (click to mute, scroll to adjust)
ClippingRectangle {
    id: root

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
    implicitWidth: Theme.iconSize + 5 + labelWidth + 24
    radius: Theme.chipHeight / 2
    color: muted ? Theme.errorContainer : Theme.surfaceContainerHigh
    border.width: 1
    border.color: muted
        ? Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.35)
        : Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, area.containsMouse ? 0.55 : 0.30)

    Behavior on color {
        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
    }
    Behavior on border.color {
        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
    }

    // Smart micro-progress fill cleanly clipped to the pill's rounded shape
    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: parent.width * root.level
        color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.16)
        visible: root.level > 0

        Behavior on width {
            NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }
    }

    // M3 State Layer
    Rectangle {
        anchors.fill: parent
        color: root.muted ? Theme.on_error_container : Theme.on_surface
        opacity: area.pressed ? Theme.statePressed : (area.containsMouse ? Theme.stateHover : 0)
        Behavior on opacity {
            NumberAnimation { duration: Theme.animFast }
        }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 5

        Text {
            text: {
                if (root.muted || root.percent === 0)
                    return "volume_off";
                if (root.percent < 33)
                    return "volume_mute";
                if (root.percent < 66)
                    return "volume_down";
                return "volume_up";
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
            font.features: ({ "tnum": 1 })
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (root.ready)
                root.sink.audio.muted = !root.sink.audio.muted;
        }
        onWheel: wheel => {
            if (!root.ready)
                return;
            const delta = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
            root.sink.audio.volume = Math.max(0, Math.min(1.5, root.sink.audio.volume + delta));
        }
    }
}
