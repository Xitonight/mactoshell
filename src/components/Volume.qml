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
    readonly property int percent: Math.round(volume * 100)
    readonly property real fillLevel: (muted || !Theme.volumeFill) ? 0 : Math.max(0, Math.min(1, volume))
    readonly property bool overAmp: !muted && percent > 100
    readonly property string volumeBucket: {
        if (muted || percent === 0)
            return "off"
        if (percent < 33)
            return "low"
        if (percent < 66)
            return "mid"
        return "high"
    }

    property int lastPercent: -1
    property string lastBucket: ""
    property bool wasOverAmp: false
    property real nudgeX: 0
    property real nudgeTarget: 0
    property real contentScale: 1.0
    property real iconScale: 1.0
    property real iconRotation: 0

    onPercentChanged: {
        if (!ready)
            return
        if (lastPercent < 0) {
            lastPercent = percent
            wasOverAmp = overAmp
            return
        }
        const delta = percent - lastPercent
        lastPercent = percent
        if (delta === 0)
            return
        const dir = delta > 0 ? 1 : -1
        if (overAmp && !wasOverAmp) {
            overAmpRecoil.restart()
        } else if (!muted) {
            nudgeTarget = dir * 1.8
            nudgeAnim.restart()
            popAnim.restart()
        }
        wasOverAmp = overAmp
    }

    onVolumeBucketChanged: {
        if (!ready)
            return
        if (lastBucket === "") {
            lastBucket = volumeBucket
            return
        }
        lastBucket = volumeBucket
        iconAnim.restart()
    }

    onMutedChanged: {
        if (!ready)
            return
        wasOverAmp = overAmp
        if (muted) {
            nudgeTarget = -1.4
            nudgeAnim.restart()
        }
    }

    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

    // One-shot scale pop on volume step (zero idle cost)
    SequentialAnimation {
        id: popAnim
        NumberAnimation {
            target: root
            property: "contentScale"
            to: 1.035
            duration: 60
            easing.type: Easing.OutCubic
        }
        SpringAnimation {
            target: root
            property: "contentScale"
            to: 1.0
            spring: 4.5
            damping: 0.38
            epsilon: 0.002
        }
    }

    // Crisp icon snap when crossing volume buckets or toggling mute
    ParallelAnimation {
        id: iconAnim
        SequentialAnimation {
            NumberAnimation {
                target: root
                property: "iconScale"
                to: 0.72
                duration: 60
                easing.type: Easing.OutCubic
            }
            SpringAnimation {
                target: root
                property: "iconScale"
                to: 1.0
                spring: 4.8
                damping: 0.28
                epsilon: 0.002
            }
        }
        SequentialAnimation {
            NumberAnimation {
                target: root
                property: "iconRotation"
                to: root.muted ? -14 : 10
                duration: 65
                easing.type: Easing.OutCubic
            }
            SpringAnimation {
                target: root
                property: "iconRotation"
                to: 0
                spring: 4.2
                damping: 0.30
                epsilon: 0.1
            }
        }
    }

    // Single short horizontal recoil when crossing above 100%
    SequentialAnimation {
        id: overAmpRecoil
        NumberAnimation {
            target: root
            property: "nudgeX"
            to: 4
            duration: 45
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: root
            property: "nudgeX"
            to: -3
            duration: 55
            easing.type: Easing.InOutCubic
        }
        SpringAnimation {
            target: root
            property: "nudgeX"
            to: 0
            spring: 4.6
            damping: 0.32
            epsilon: 0.1
        }
    }

    // Directional horizontal impulse on volume change / mute (zero idle cost)
    SequentialAnimation {
        id: nudgeAnim
        NumberAnimation {
            target: root
            property: "nudgeX"
            to: root.nudgeTarget
            duration: 50
            easing.type: Easing.OutCubic
        }
        SpringAnimation {
            target: root
            property: "nudgeX"
            to: 0
            spring: 5.0
            damping: 0.42
            epsilon: 0.1
        }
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
    color: {
        if (muted)
            return Theme.errorContainer
        if (overAmp)
            return Theme.tertiaryContainer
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
    Behavior on color {
        ColorAnimation {
            duration: Theme.animFast
            easing.type: Easing.OutCubic
        }
    }

    // Clipped full-pill primary fill with pixel-aligned inverted text wipe
    Item {
        id: fillClip
        z: 1
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: parent.width * root.fillLevel
        clip: true
        visible: width > 0.5

        Behavior on width {
            SpringAnimation {
                spring: 3.6
                damping: 0.36
                epsilon: 0.25
            }
        }

        Rectangle {
            width: root.width
            height: root.height
            topLeftRadius: root.topLeftRadius
            bottomLeftRadius: root.bottomLeftRadius
            topRightRadius: root.topRightRadius
            bottomRightRadius: root.bottomRightRadius
            color: root.overAmp ? Theme.tertiary : Theme.primary

            Behavior on color {
                ColorAnimation {
                    duration: Theme.animFast
                    easing.type: Easing.OutCubic
                }
            }

            RowLayout {
                anchors.centerIn: parent
                spacing: 5
                scale: root.contentScale
                transform: Translate {
                    x: root.nudgeX
                }

                Text {
                    text: iconText.text
                    color: root.overAmp ? Theme.on_tertiary : Theme.on_primary
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.iconSize
                    transformOrigin: Item.Center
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
                    Layout.preferredWidth: root.labelWidth
                    horizontalAlignment: root.muted ? Text.AlignHCenter : Text.AlignRight
                    text: root.muted ? "Mute" : `${root.percent}%`
                    color: root.overAmp ? Theme.on_tertiary : Theme.on_primary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLabelMedium
                    font.weight: Font.Medium
                    font.features: ({
                            "tnum": 1
                        })

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.animFast
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }
        }
    }

    // M3 State Layer (above fill so hover/press feedback stays visible)
    Rectangle {
        z: 2
        anchors.fill: parent
        topLeftRadius: root.topLeftRadius
        bottomLeftRadius: root.bottomLeftRadius
        topRightRadius: root.topRightRadius
        bottomRightRadius: root.bottomRightRadius
        color: {
            if (root.muted)
                return Theme.on_error_container
            if (root.overAmp)
                return Theme.on_tertiary_container
            return Theme.on_surface
        }
        opacity: area.pressed ? Theme.statePressed : (area.containsMouse ? Theme.stateHover : 0)
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.animFast
            }
        }
    }

    // Base RowLayout (below fill clip)
    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 5
        scale: root.contentScale
        transform: Translate {
            x: root.nudgeX
        }

        Text {
            id: iconText
            text: {
                if (root.volumeBucket === "off")
                    return "volume_off"
                if (root.volumeBucket === "low")
                    return "volume_mute"
                if (root.volumeBucket === "mid")
                    return "volume_down"
                return "volume_up"
            }
            color: {
                if (root.muted)
                    return Theme.on_error_container
                if (root.overAmp)
                    return Theme.tertiary
                return Theme.primary
            }
            font.family: Theme.iconFontFamily
            font.pixelSize: Theme.iconSize
            transformOrigin: Item.Center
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
            Layout.preferredWidth: root.labelWidth
            horizontalAlignment: root.muted ? Text.AlignHCenter : Text.AlignRight
            text: root.muted ? "Mute" : `${root.percent}%`
            color: {
                if (root.muted)
                    return Theme.on_error_container
                if (root.overAmp)
                    return Theme.on_tertiary_container
                return Theme.on_surface
            }
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLabelMedium
            font.weight: Font.Medium
            font.features: ({
                    "tnum": 1
                })

            Behavior on color {
                ColorAnimation {
                    duration: Theme.animFast
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    MouseArea {
        id: area
        z: 3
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
