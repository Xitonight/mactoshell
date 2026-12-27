import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import Quickshell.Widgets
import ".."

// Auto-hiding Material Design 3 chip for active MPRIS media player
ClippingRectangle {
    id: root

    readonly property var player: {
        const players = Mpris.players.values;
        for (let i = 0; i < players.length; i++) {
            if (players[i].isPlaying)
                return players[i];
        }
        return players.length > 0 ? players[0] : null;
    }

    readonly property bool isPlaying: player !== null && player.isPlaying
    readonly property bool hasTrack: player !== null && (player.trackTitle || "").length > 0
    property real progress: 0

    function updateProgress() {
        if (player && player.length > 0)
            progress = Math.max(0, Math.min(1, player.position / player.length));
        else
            progress = 0;
    }

    onPlayerChanged: updateProgress()

    visible: hasTrack
    implicitHeight: Theme.chipHeight
    implicitWidth: visible ? Math.min(row.implicitWidth + 26, 280) : 0
    radius: Theme.chipHeight / 2
    color: isPlaying ? Theme.secondaryContainer : Theme.surfaceContainerHigh
    border.width: 1
    border.color: isPlaying
        ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.30)
        : Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, area.containsMouse ? 0.55 : 0.30)

    Behavior on implicitWidth {
        NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
    }
    Behavior on color {
        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
    }
    Behavior on border.color {
        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
    }

    // Keep track progress smoothly refreshed while playing
    Timer {
        interval: 1000
        running: root.isPlaying && root.player !== null && root.player.length > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: root.updateProgress()
    }

    // Subtle track progress sweep cleanly clipped to the pill's rounded shape
    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: parent.width * root.progress
        color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.14)
        visible: root.progress > 0

        Behavior on width {
            NumberAnimation { duration: 400; easing.type: Easing.OutCubic }
        }
    }

    // M3 State Layer
    Rectangle {
        anchors.fill: parent
        color: root.isPlaying ? Theme.on_secondary_container : Theme.on_surface
        opacity: area.pressed ? Theme.statePressed : (area.containsMouse ? Theme.stateHover : 0)
        Behavior on opacity {
            NumberAnimation { duration: Theme.animFast }
        }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        width: Math.min(implicitWidth, root.width - 24)
        spacing: 7

        // Minimal 3-bar audio pulse when playing
        Row {
            id: eq
            Layout.alignment: Qt.AlignVCenter
            spacing: 2
            visible: root.isPlaying

            Repeater {
                model: [
                    { min: 4, max: 12, dur: 520 },
                    { min: 5, max: 15, dur: 410 },
                    { min: 3, max: 10, dur: 610 }
                ]

                delegate: Rectangle {
                    required property var modelData
                    width: 2.5
                    height: modelData.min
                    radius: Theme.cornerFull
                    color: Theme.primary
                    anchors.verticalCenter: parent.verticalCenter

                    SequentialAnimation on height {
                        running: root.isPlaying
                        loops: Animation.Infinite
                        NumberAnimation {
                            to: modelData.max
                            duration: modelData.dur
                            easing.type: Easing.InOutSine
                        }
                        NumberAnimation {
                            to: modelData.min
                            duration: modelData.dur
                            easing.type: Easing.InOutSine
                        }
                    }
                }
            }
        }

        Text {
            visible: !root.isPlaying
            text: "play_arrow"
            color: Theme.on_surface_variant
            font.family: Theme.iconFontFamily
            font.pixelSize: Theme.iconSize
        }

        Text {
            Layout.fillWidth: true
            text: root.player ? root.player.trackTitle : ""
            color: root.isPlaying ? Theme.on_secondary_container : Theme.on_surface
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
