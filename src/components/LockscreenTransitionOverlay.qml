import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import ".."

// Desktop-to-lock "glass" transition overlay with real MultiEffect Gaussian blur.
// Covers the live desktop during `preLocking` (real lock) or preview replay,
// then hands off seamlessly to LockscreenSurface once WlSessionLock.secure is true.
Item {
    id: root

    required property var targetScreen
    property bool active: false

    // Normalized animation progress 0.0 (live desktop) -> 1.0 (fully covered)
    property real progress: 0
    readonly property real easeOut: 1 - Math.pow(1 - Math.max(0, Math.min(1, progress)), 3)
    readonly property real wallpaperFade: Math.max(0, Math.min(1, (root.progress - 0.25) / 0.60))

    signal finished

    function start() {
        enterAnim.stop()
        progress = 0
        if (desktopSnap.captureSource)
            desktopSnap.captureFrame()
        enterAnim.duration = Theme.lockPreLockDuration
        enterAnim.restart()
    }

    onActiveChanged: {
        if (active)
            root.start()
        else
            enterAnim.stop()
    }

    NumberAnimation {
        id: enterAnim
        target: root
        property: "progress"
        from: 0
        to: 1
        duration: Theme.lockPreLockDuration
        easing.type: Easing.Linear
        onFinished: root.finished()
    }

    // --- 1. Live Desktop Snapshot (single static frame, zero continuous capture) ---
    ScreencopyView {
        id: desktopSnap
        anchors.fill: parent
        captureSource: root.targetScreen
        live: false
        paintCursor: false
        visible: hasContent
        transformOrigin: Item.Center

        onHasContentChanged: {
            if (hasContent)
                shaderSourceTex.scheduleUpdate()
        }
    }

    // Capture the desktop snapshot once (live: false) instead of re-sampling every frame
    ShaderEffectSource {
        id: shaderSourceTex
        anchors.fill: parent
        sourceItem: desktopSnap.hasContent ? desktopSnap : null
        live: false
        hideSource: true
        visible: false
        smooth: true
    }

    // --- 2. Real Gaussian Blur on the Desktop Snapshot (blurMax: 64) ---
    MultiEffect {
        anchors.fill: parent
        source: desktopSnap.hasContent ? shaderSourceTex : null
        visible: source !== null
        blurEnabled: visible
        blur: root.easeOut
        blurMax: 64
        saturation: -0.12 * root.easeOut
        autoPaddingEnabled: false
        // Slight overscan avoids dark edge vignette bleed from the blur kernel
        scale: 1.03 - (1.0 - Theme.lockGlassScale) * root.easeOut
    }

    // --- 3. Crossfade to Blurred Lockscreen Wallpaper (matches LockscreenSurface by 0.85) ---
    Image {
        id: overlayWallpaper
        anchors.fill: parent
        source: Wallpaper.imageUrl
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        cache: true
        smooth: true
        visible: false
    }

    ShaderEffectSource {
        id: wallpaperSourceTex
        anchors.fill: parent
        sourceItem: (Wallpaper.imageUrl !== "" && overlayWallpaper.status === Image.Ready) ? overlayWallpaper : null
        live: false
        hideSource: true
        visible: false
        smooth: true
    }

    MultiEffect {
        anchors.fill: parent
        source: wallpaperSourceTex.sourceItem !== null ? wallpaperSourceTex : null
        visible: source !== null && root.wallpaperFade > 0.005
        blurEnabled: visible
        blur: 1.0
        blurMax: 64
        saturation: -0.10
        autoPaddingEnabled: false
        scale: 1.03
        opacity: root.wallpaperFade
    }

    // --- 4. Translucent M3 Scrim ---
    Rectangle {
        anchors.fill: parent
        color: Theme.scrim
        opacity: root.easeOut * Theme.lockBackdropDim
    }

    // --- 5. Tight-Glyph Hero Metrics (matches LockscreenSurface.qml pixel-for-pixel) ---
    FontMetrics {
        id: overlayClockFontMetrics
        font.family: Theme.displayFontFamily
        font.pixelSize: Theme.lockClockSize
        font.weight: Font.Bold
    }

    TextMetrics {
        id: overlayClockTextMetrics
        font.family: Theme.displayFontFamily
        font.pixelSize: Theme.lockClockSize
        font.weight: Font.Bold
        text: "00"
    }

    readonly property real overlayInkHeight: Math.max(1, Math.ceil(overlayClockTextMetrics.tightBoundingRect.height))
    readonly property real overlayInkTopOffset: -(overlayClockFontMetrics.ascent + overlayClockTextMetrics.tightBoundingRect.y)

    // Matching top-right battery readout
    Row {
        visible: Lockscreen.hasBattery
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 28
        spacing: 6
        opacity: Math.max(0, Math.min(1, root.progress / 0.45)) * 0.85

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Lockscreen.batteryIcon
            font.family: Theme.iconFontFamily
            font.pixelSize: Theme.lockBatteryIconSize
            color: Lockscreen.batteryCharging ? Theme.primary : Theme.on_surface
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: `${Lockscreen.batteryPercent}%`
            font.family: Theme.displayFontFamily
            font.pixelSize: Theme.lockBatterySize
            font.weight: Font.Medium
            font.features: ({
                    "tnum": 1
                })
            color: Theme.on_surface
        }
    }

    // Centered hero stack (lock icon + stacked clock + date), settled at opacity 1.0 by progress = 0.45
    Column {
        anchors.centerIn: parent
        spacing: 12
        opacity: Math.max(0, Math.min(1, root.progress / 0.45))
        scale: 1.06 - 0.06 * Math.min(1, root.easeOut / 0.85)

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Theme.lockIconContainerSize
            height: Theme.lockIconContainerSize

            Rectangle {
                anchors.fill: parent
                visible: Lockscreen.lockIconContained
                radius: height / 2
                color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.78)
                border.width: 1
                border.color: Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, 0.4)
            }

            Text {
                anchors.centerIn: parent
                text: "lock"
                font.family: Theme.iconFontFamily
                font.pixelSize: Theme.lockIconSize
                font.weight: Font.Medium
                color: Lockscreen.accentClock ? Theme.primary : Theme.on_surface
            }
        }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.lockClockRowGap

            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: glassHourText.implicitWidth
                height: root.overlayInkHeight

                Text {
                    id: glassHourText
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: root.overlayInkTopOffset
                    text: Time.hours
                    renderType: Text.CurveRendering
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.lockClockSize
                    font.weight: Font.Bold
                    font.letterSpacing: Theme.lockClockLetterSpacing
                    font.features: ({
                            "tnum": 1
                        })
                    color: Lockscreen.accentClock ? Theme.primary : Theme.on_surface
                }
            }

            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: glassMinuteText.implicitWidth
                height: root.overlayInkHeight

                Text {
                    id: glassMinuteText
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: root.overlayInkTopOffset
                    text: Time.minutes
                    renderType: Text.CurveRendering
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.lockClockSize
                    font.weight: Font.Bold
                    font.letterSpacing: Theme.lockClockLetterSpacing
                    font.features: ({
                            "tnum": 1
                        })
                    color: Lockscreen.accentClock ? Theme.on_primary_container : Theme.on_surface
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Time.dateLock
            font.family: Theme.displayFontFamily
            font.pixelSize: Theme.lockDateSize
            font.weight: Font.Medium
            font.letterSpacing: 0.4
            color: Qt.rgba(Theme.on_surface.r, Theme.on_surface.g, Theme.on_surface.b, 0.88)
        }
    }
}
