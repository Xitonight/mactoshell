import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import ".."

// Auto-hiding Material Design 3 chip for active MPRIS media player
Rectangle {
    id: root

    readonly property var player: {
        const players = Mpris.players.values;
        for (let i = 0; i < players.length; i++) {
            if (players[i].isPlaying)
                return players[i];
        }
        return players.length > 0 ? players[0] : null;
    }

    readonly property bool hasTrack: player !== null && (player.trackTitle || "").length > 0

    visible: hasTrack
    implicitHeight: Theme.chipHeight
    implicitWidth: visible ? Math.min(row.implicitWidth + 20, 240) : 0
    radius: Theme.cornerFull
    color: player && player.isPlaying ? Theme.secondaryContainer : Theme.surfaceContainerHigh

    Behavior on color {
        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
    }

    // M3 State Layer
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: root.player && root.player.isPlaying ? Theme.on_secondary_container : Theme.on_surface
        opacity: area.pressed ? Theme.statePressed : (area.containsMouse ? Theme.stateHover : 0)
        Behavior on opacity {
            NumberAnimation { duration: Theme.animFast }
        }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        width: Math.min(implicitWidth, root.width - 20)
        spacing: 6

        Text {
            text: root.player && root.player.isPlaying ? "pause" : "play_arrow"
            color: root.player && root.player.isPlaying ? Theme.on_secondary_container : Theme.on_surface_variant
            font.family: Theme.iconFontFamily
            font.pixelSize: Theme.iconSize
        }

        Text {
            Layout.fillWidth: true
            text: root.player ? root.player.trackTitle : ""
            color: root.player && root.player.isPlaying ? Theme.on_secondary_container : Theme.on_surface
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLabelMedium
            font.weight: Font.Medium
            elide: Text.ElideRight
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (!root.player)
                return;
            if (mouse.button === Qt.LeftButton && root.player.canTogglePlaying)
                root.player.togglePlaying();
            else if (mouse.button === Qt.RightButton && root.player.canGoNext)
                root.player.next();
        }
    }
}
