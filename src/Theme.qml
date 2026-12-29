pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Path written by matugen (see matugen/colors-quickshell.json)
    readonly property string colorsPath: `${Quickshell.env("HOME")}/.cache/matugen/quickshell-colors.json`

    // --- Material Design 3 Color Roles (Tonal Dark Default Fallback) ---
    property color background: "#141218"
    property color on_background: "#E6E0E9"

    property color surface: "#141218"
    property color surfaceDim: "#141218"
    property color surfaceBright: "#3B383E"
    property color surfaceContainerLowest: "#0F0D13"
    property color surfaceContainerLow: "#1D1B20"
    property color surfaceContainer: "#211F26"
    property color surfaceContainerHigh: "#2B2930"
    property color surfaceContainerHighest: "#36343B"

    property color on_surface: "#E6E0E9"
    property color on_surface_variant: "#CAC4D0"
    property color surfaceVariant: "#49454F"

    property color primary: "#D0BCFF"
    property color on_primary: "#381E72"
    property color primaryContainer: "#4F378B"
    property color on_primary_container: "#EADDFF"

    property color secondary: "#CCC2DC"
    property color on_secondary: "#332D41"
    property color secondaryContainer: "#4A4458"
    property color on_secondary_container: "#E8DEF8"

    property color tertiary: "#EFB8C8"
    property color on_tertiary: "#492532"
    property color tertiaryContainer: "#633B48"
    property color on_tertiary_container: "#FFD8E4"

    property color error: "#F2B8B5"
    property color on_error: "#601410"
    property color errorContainer: "#8C1D18"
    property color on_error_container: "#F9DEDC"

    property color outline: "#938F99"
    property color outlineVariant: "#49454F"
    property color shadow: "#000000"
    property color scrim: "#000000"

    // --- Material Design 3 Typography ---
    readonly property string fontFamily: "Roboto"
    readonly property string displayFontFamily: "Google Sans Flex"
    readonly property string iconFontFamily: "Material Symbols Rounded"

    readonly property int fontSizeTitleSmall: 17
    readonly property int fontSizeLabelLarge: 16
    readonly property int fontSizeLabelMedium: 15
    readonly property int fontSizeLabelSmall: 13
    readonly property int iconSize: 21

    // --- Material Design 3 Shape Scale ---
    readonly property int cornerXs: 4
    readonly property int cornerSm: 8
    readonly property int cornerMd: 12
    readonly property int cornerLg: 16
    readonly property int cornerXl: 28
    readonly property int cornerFull: 9999

    // --- Material Design 3 Motion & State Layers ---
    readonly property int animFast: 150
    readonly property int animNormal: 260
    readonly property int animColor: 320

    // M3 Expressive Motion Physics Specs (https://m3.material.io/styles/motion/overview/specs)
    // Spatial springs (underdamped: subtle overshoot for position, scale, size, rotation)
    readonly property real springFastSpatialDamping: 0.6
    readonly property real springFastSpatialStiffness: 800
    readonly property real springDefaultSpatialDamping: 0.8
    readonly property real springDefaultSpatialStiffness: 380
    readonly property real springSlowSpatialDamping: 0.8
    readonly property real springSlowSpatialStiffness: 200

    // Effects specs (critically damped: zero overshoot for opacity and color)
    readonly property real springFastEffectsDamping: 1.0
    readonly property real springFastEffectsStiffness: 3800
    readonly property real springDefaultEffectsDamping: 1.0
    readonly property real springDefaultEffectsStiffness: 1600
    readonly property real springSlowEffectsDamping: 1.0
    readonly property real springSlowEffectsStiffness: 800

    // Equivalent durations (ms) for QML NumberAnimation/ColorAnimation effects
    readonly property int effectsFastDuration: 150
    readonly property int effectsDefaultDuration: 220
    readonly property int effectsSlowDuration: 380
    readonly property int wallpaperFadeDuration: 520

    readonly property real stateHover: 0.08
    readonly property real statePressed: 0.12
    readonly property real borderAlpha: 0.45

    // --- Bar Layout Metrics ---
    readonly property int barHeight: 52
    readonly property int barCornerRadius: 16
    readonly property int barMarginTop: 0
    readonly property int barMarginSide: 0
    readonly property int pillGap: 8
    readonly property int pillPaddingX: 16
    readonly property int chipHeight: 38

    // --- Bar Feature Toggles ---
    property bool volumeFill: false

    // --- Workspace Connected Button Group Metrics ---
    readonly property int wsHeight: 30
    readonly property int wsTrackPad: 4
    readonly property int wsGap: 3
    readonly property int wsInnerRadius: 6
    readonly property int wsOuterRadius: 15
    readonly property int wsActiveMinWidth: 46
    readonly property int wsOccupiedMinWidth: 32
    readonly property int wsEmptyWidth: 22
    readonly property int wsEmptyDotSize: 6
    readonly property int wsAnimDuration: 280

    // --- Notification Layout Metrics ---
    readonly property int notifWidth: 440
    readonly property int notifCenterWidth: 460
    readonly property int notifCenterMaxHeight: 640
    readonly property int notifFontSizeTitle: 18
    readonly property int notifFontSizeBody: 16
    readonly property int notifFontSizeMeta: 14
    readonly property int notifIconSize: 18
    readonly property int notifDefaultTimeout: 5000
    readonly property int notifLowTimeout: 3500
    readonly property int notifMaxPopups: 4
    readonly property int notifCoalesceWindow: 5000

    // --- OSD Layout Metrics (M3 Expressive Large Slider) ---
    readonly property int osdWidth: 340
    readonly property int osdHeight: 56
    readonly property int osdBottomMargin: 48
    readonly property int osdTimeout: 1500
    readonly property int osdTrackHeight: 56
    readonly property int osdHandleWidth: 4
    readonly property int osdHandleHeight: 68
    readonly property int osdTrackGap: 6
    readonly property int osdTrackOuterRadius: 16
    readonly property int osdTrackInnerRadius: 2
    readonly property int osdStopIndicatorSize: 5
    readonly property int osdIconSize: 26
    readonly property int osdIndicatorHeight: 36
    readonly property int osdIndicatorGap: 10

    // --- Lockscreen Layout Metrics ---
    readonly property int lockClockSize: 192
    readonly property real lockClockLetterSpacing: -4
    readonly property int lockClockRowGap: 12
    readonly property int lockClockShiftY: -80
    readonly property real lockClockActiveScale: 0.78
    readonly property int lockDateSize: 26
    readonly property int lockIconSize: 36
    readonly property int lockIconContainerSize: 64
    readonly property int lockInputWidth: 364
    readonly property int lockInputHeight: 64
    readonly property int lockLoadingSize: 56
    readonly property int lockDotSize: 13
    readonly property int lockDotGap: 8
    readonly property real lockBackdropDim: 0.60
    readonly property int lockInactivityTimeout: 12000
    readonly property int lockBatterySize: 14
    readonly property int lockBatteryIconSize: 18
    readonly property int lockPreLockDuration: 460
    readonly property real lockGlassScale: 0.96

    // --- WhichKey Layout Metrics (M3 Expressive / Pixel Sheet) ---
    readonly property int whichKeyMaxWidth: 760
    readonly property int whichKeyMaxHeight: 560
    readonly property int whichKeyColumnWidth: 236
    readonly property int whichKeyGap: 8
    readonly property int whichKeyTileHeight: 50
    readonly property int whichKeyKeycapSize: 28
    readonly property int whichKeyIconSize: 20
    readonly property int whichKeyMargin: 20
    readonly property real whichKeyScrimOpacity: 0.28

    // --- Region Selector Layout Metrics (M3 Expressive slurp substitute) ---
    readonly property real regionScrimOpacity: 0.45
    readonly property int regionCornerRadius: cornerLg
    readonly property int regionBorderWidth: 2
    readonly property int regionGuideWidth: 2
    readonly property int regionGuideDash: 4
    readonly property int regionGuideGap: 5
    readonly property real regionGuideOpacity: 0.65
    readonly property int regionBadgeOffset: 10
    readonly property int regionToolbarBottomMargin: 28
    readonly property int regionToolbarHeight: 48
    readonly property int regionToolbarPad: 5
    readonly property int regionBtnGap: 3
    readonly property int regionBtnHeight: 38
    readonly property int regionBtnInnerRadius: 8
    readonly property int regionBtnOuterRadius: 19
    readonly property int regionAnimDuration: 260
    readonly property int regionConfirmDuration: 120

    function applyPalette(jsonText) {
        if (!jsonText || jsonText.trim().length === 0)
            return
        try {
            const p = JSON.parse(jsonText)
            const keys = ["background", "onBackground", "surface", "surfaceDim", "surfaceBright", "surfaceContainerLowest", "surfaceContainerLow", "surfaceContainer", "surfaceContainerHigh", "surfaceContainerHighest", "onSurface", "onSurfaceVariant", "surfaceVariant", "primary", "onPrimary", "primaryContainer", "onPrimaryContainer", "secondary", "onSecondary", "secondaryContainer", "onSecondaryContainer", "tertiary", "onTertiary", "tertiaryContainer", "onTertiaryContainer", "error", "onError", "errorContainer", "onErrorContainer", "outline", "outlineVariant", "shadow", "scrim"]
            const keyMap = {
                onBackground: "on_background",
                onSurface: "on_surface",
                onSurfaceVariant: "on_surface_variant",
                onPrimary: "on_primary",
                onPrimaryContainer: "on_primary_container",
                onSecondary: "on_secondary",
                onSecondaryContainer: "on_secondary_container",
                onTertiary: "on_tertiary",
                onTertiaryContainer: "on_tertiary_container",
                onError: "on_error",
                onErrorContainer: "on_error_container"
            }
            for (const key of keys) {
                if (typeof p[key] === "string" && p[key].length > 0) {
                    const targetKey = keyMap[key] || key
                    root[targetKey] = p[key]
                }
            }
        } catch (err) {
            console.warn("Theme: failed to parse matugen colors:", err)
        }
    }

    function reload() {
        colorsFile.reload()
    }

    // Automatically watches matugen output file and hot-reloads colors with zero flicker
    FileView {
        id: colorsFile
        path: root.colorsPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.applyPalette(text())
        onLoadFailed: err => {
        // Silently keep fallback M3 palette if matugen hasn't generated the file yet
        }
    }

    // Optional explicit IPC hooks: `qs ipc call theme ...`
    IpcHandler {
        target: "theme"
        function reload(): void {
            root.reload()
        }
        function toggleVolumeFill(): void {
            root.volumeFill = !root.volumeFill
        }
        function setVolumeFill(enabled: bool): void {
            root.volumeFill = enabled
        }
    }

    // Smooth tonal transitions when wallpaper palette updates
    Behavior on surfaceContainer {
        ColorAnimation {
            duration: root.animColor
            easing.type: Easing.OutCubic
        }
    }
    Behavior on surfaceContainerHigh {
        ColorAnimation {
            duration: root.animColor
            easing.type: Easing.OutCubic
        }
    }
    Behavior on surfaceContainerHighest {
        ColorAnimation {
            duration: root.animColor
            easing.type: Easing.OutCubic
        }
    }
    Behavior on on_surface {
        ColorAnimation {
            duration: root.animColor
            easing.type: Easing.OutCubic
        }
    }
    Behavior on on_surface_variant {
        ColorAnimation {
            duration: root.animColor
            easing.type: Easing.OutCubic
        }
    }
    Behavior on primary {
        ColorAnimation {
            duration: root.animColor
            easing.type: Easing.OutCubic
        }
    }
    Behavior on on_primary {
        ColorAnimation {
            duration: root.animColor
            easing.type: Easing.OutCubic
        }
    }
    Behavior on primaryContainer {
        ColorAnimation {
            duration: root.animColor
            easing.type: Easing.OutCubic
        }
    }
    Behavior on on_primary_container {
        ColorAnimation {
            duration: root.animColor
            easing.type: Easing.OutCubic
        }
    }
    Behavior on secondaryContainer {
        ColorAnimation {
            duration: root.animColor
            easing.type: Easing.OutCubic
        }
    }
    Behavior on on_secondary_container {
        ColorAnimation {
            duration: root.animColor
            easing.type: Easing.OutCubic
        }
    }
    Behavior on outlineVariant {
        ColorAnimation {
            duration: root.animColor
            easing.type: Easing.OutCubic
        }
    }
    Behavior on error {
        ColorAnimation {
            duration: root.animColor
            easing.type: Easing.OutCubic
        }
    }
    Behavior on errorContainer {
        ColorAnimation {
            duration: root.animColor
            easing.type: Easing.OutCubic
        }
    }
    Behavior on on_error_container {
        ColorAnimation {
            duration: root.animColor
            easing.type: Easing.OutCubic
        }
    }
}
