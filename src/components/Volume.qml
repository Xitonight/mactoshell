import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import ".."

// Material Design 3 PipeWire volume chip (click to mute, scroll to adjust)
Rectangle {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool ready: sink !== null && sink.audio !== null
    readonly property bool muted: ready ? sink.audio.muted : false
    readonly property real volume: ready ? sink.audio.volume : 0
    readonly property int percent: Math.round(volume * 100)

    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

    implicitHeight: Theme.chipHeight
    implicitWidth: row.implicitWidth + 16
    radius: Theme.cornerFull
    color: muted ? Theme.errorContainer : Theme.surfaceContainerHigh

    Behavior on color {
        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
    }

    // M3 State Layer
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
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
            text: root.muted ? "Mute" : `${root.percent}%`
            color: root.muted ? Theme.on_error_container : Theme.on_surface
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLabelMedium
            font.weight: Font.Medium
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
