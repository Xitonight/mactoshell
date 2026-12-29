import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import ".."

// Material Design 3 Expressive region selector overlay (slurp substitute)
// Renders live over all monitors with a rounded-corner cutout, crosshair + rule-of-thirds
// guidelines, dynamic matugen colors, and a connected M3 button group mode switcher (R/W/S).
Scope {
    Variants {
        model: Quickshell.screens

        // qmllint disable uncreatable-type
        PanelWindow {
            id: overlayWin
            required property var modelData
            screen: modelData

            readonly property string focusedMonitorName: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
            readonly property bool isTargetScreen: {
                if (focusedMonitorName.length > 0)
                    return modelData.name === focusedMonitorName
                return Quickshell.screens.length > 0 && modelData === Quickshell.screens[0]
            }

            // Local pointer & selection state
            property bool cursorInScreen: false
            property real cursorX: 0
            property real cursorY: 0
            property bool dragging: false
            property real dragStartX: 0
            property real dragStartY: 0
            property real dragCurX: 0
            property real dragCurY: 0
            property var hoveredWindow: null

            // Computed target selection rectangle in LOCAL screen coordinates
            readonly property var targetRect: {
                if (RegionSelector.mode === "region") {
                    if (!dragging)
                        return null
                    const x1 = Math.max(0, Math.min(dragStartX, dragCurX))
                    const y1 = Math.max(0, Math.min(dragStartY, dragCurY))
                    const x2 = Math.min(overlayWin.width, Math.max(dragStartX, dragCurX))
                    const y2 = Math.min(overlayWin.height, Math.max(dragStartY, dragCurY))
                    return {
                        x: x1,
                        y: y1,
                        width: Math.max(0, x2 - x1),
                        height: Math.max(0, y2 - y1),
                        label: ""
                    }
                }
                if (RegionSelector.mode === "window") {
                    if (!cursorInScreen || !hoveredWindow)
                        return null
                    const lx = Math.max(0, hoveredWindow.x - modelData.x)
                    const ly = Math.max(0, hoveredWindow.y - modelData.y)
                    const rx = Math.min(overlayWin.width, hoveredWindow.x + hoveredWindow.width - modelData.x)
                    const ry = Math.min(overlayWin.height, hoveredWindow.y + hoveredWindow.height - modelData.y)
                    if (rx <= lx || ry <= ly)
                        return null
                    return {
                        x: lx,
                        y: ly,
                        width: rx - lx,
                        height: ry - ly,
                        label: hoveredWindow.className || hoveredWindow.title || ""
                    }
                }
                if (RegionSelector.mode === "screen") {
                    if (!cursorInScreen)
                        return null
                    return {
                        x: 0,
                        y: 0,
                        width: overlayWin.width,
                        height: overlayWin.height,
                        label: modelData.name || ""
                    }
                }
                return null
            }

            readonly property bool hasSelection: targetRect !== null && targetRect.width >= 2 && targetRect.height >= 2
            property bool springReady: false
            readonly property bool animateSelection: RegionSelector.mode === "window" && !dragging && springReady
            property real enterScale: 1.0
            property real enterOpacity: 1.0

            function triggerSelectionEnterAnim() {
                springReady = false
                enterScale = 0.965
                enterOpacity = 0.0
                enterAnim.restart()
                overlayCanvas.requestPaint()
                Qt.callLater(() => {
                    if (RegionSelector.mode === "window" && overlayWin.hasSelection)
                        overlayWin.springReady = true
                })
            }

            ParallelAnimation {
                id: enterAnim
                NumberAnimation {
                    target: overlayWin
                    property: "enterScale"
                    from: 0.965
                    to: 1.0
                    duration: 200
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: overlayWin
                    property: "enterOpacity"
                    from: 0.0
                    to: 1.0
                    duration: 160
                    easing.type: Easing.OutCubic
                }
            }

            function resetState() {
                dragging = false
                springReady = false
                hoveredWindow = null
                cursorInScreen = false
                enterAnim.stop()
                enterScale = 1.0
                enterOpacity = 1.0
            }

            function updateHoveredWindow() {
                if (RegionSelector.mode !== "window" || !cursorInScreen) {
                    hoveredWindow = null
                    return
                }
                hoveredWindow = RegionSelector.windowAt(modelData.x + cursorX, modelData.y + cursorY)
            }

            visible: RegionSelector.shown || (!RegionSelector.instantHide && rootFade.opacity > 0.01)
            color: "transparent"

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-region"
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: (RegionSelector.shown && isTargetScreen) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            Connections {
                target: RegionSelector
                function onShownChanged() {
                    if (RegionSelector.shown) {
                        overlayWin.dragging = false
                        overlayWin.updateHoveredWindow()
                        overlayCanvas.requestPaint()
                        if (overlayWin.isTargetScreen)
                            keyScope.forceActiveFocus()
                    } else {
                        overlayWin.resetState()
                    }
                }
                function onModeChanged() {
                    overlayWin.dragging = false
                    overlayWin.springReady = false
                    overlayWin.updateHoveredWindow()
                    if (RegionSelector.mode !== "region" && overlayWin.hasSelection)
                        overlayWin.triggerSelectionEnterAnim()
                    else {
                        enterAnim.stop()
                        overlayWin.enterScale = 1.0
                        overlayWin.enterOpacity = 1.0
                    }
                    overlayCanvas.requestPaint()
                }
                function onClientsChanged() {
                    overlayWin.updateHoveredWindow()
                    overlayCanvas.requestPaint()
                }
                function onCursorSerialChanged() {
                    if (!RegionSelector.shown)
                        return
                    const gx = RegionSelector.initialCursorX
                    const gy = RegionSelector.initialCursorY
                    if (gx >= overlayWin.modelData.x && gx < overlayWin.modelData.x + overlayWin.width && gy >= overlayWin.modelData.y && gy < overlayWin.modelData.y + overlayWin.height) {
                        overlayWin.cursorX = gx - overlayWin.modelData.x
                        overlayWin.cursorY = gy - overlayWin.modelData.y
                        overlayWin.cursorInScreen = true
                        if (RegionSelector.mode === "window") {
                            overlayWin.updateHoveredWindow()
                            if (overlayWin.hasSelection && !overlayWin.springReady)
                                overlayWin.triggerSelectionEnterAnim()
                            overlayCanvas.requestPaint()
                        } else if (RegionSelector.mode === "screen") {
                            overlayWin.triggerSelectionEnterAnim()
                        }
                    }
                }
            }

            Connections {
                target: Theme
                function onScrimChanged() {
                    overlayCanvas.requestPaint()
                }
                function onPrimaryChanged() {
                    overlayCanvas.requestPaint()
                }
                function onOn_surfaceChanged() {
                    overlayCanvas.requestPaint()
                }
            }

            Item {
                id: keyScope
                anchors.fill: parent
                focus: true

                Keys.onPressed: event => {
                    RegionSelector.handleKeyEvent(event)
                }

                Item {
                    id: rootFade
                    anchors.fill: parent
                    visible: !RegionSelector.clearing
                    opacity: (RegionSelector.shown && !RegionSelector.confirming && !RegionSelector.clearing) ? 1 : 0

                    Behavior on opacity {
                        enabled: !RegionSelector.clearing
                        NumberAnimation {
                            duration: RegionSelector.confirming ? Theme.regionConfirmDuration : Theme.effectsFastDuration
                            easing.type: Easing.OutCubic
                        }
                    }

                    // 1. Live scrim with rounded-corner cutout, crosshair & rule-of-thirds guidelines
                    Canvas {
                        id: overlayCanvas
                        anchors.fill: parent
                        renderTarget: Canvas.FramebufferObject
                        renderStrategy: Canvas.Cooperative

                        function roundedRectPath(ctx, x, y, w, h, r) {
                            const cr = Math.max(0, Math.min(r, w / 2, h / 2))
                            ctx.beginPath()
                            ctx.moveTo(x + cr, y)
                            ctx.lineTo(x + w - cr, y)
                            ctx.arcTo(x + w, y, x + w, y + cr, cr)
                            ctx.lineTo(x + w, y + h - cr)
                            ctx.arcTo(x + w, y + h, x + w - cr, y + h, cr)
                            ctx.lineTo(x + cr, y + h)
                            ctx.arcTo(x, y + h, x, y + h - cr, cr)
                            ctx.lineTo(x, y + cr)
                            ctx.arcTo(x, y, x + cr, y, cr)
                            ctx.closePath()
                        }

                        function rgbaString(c, alpha) {
                            return `rgba(${Math.round(c.r * 255)}, ${Math.round(c.g * 255)}, ${Math.round(c.b * 255)}, ${alpha})`
                        }

                        function drawDashedLine(ctx, x1, y1, x2, y2, dash, gap) {
                            const dLen = (typeof dash === "number" && dash > 0) ? dash : 4
                            const gLen = (typeof gap === "number" && gap > 0) ? gap : 5
                            const step = dLen + gLen
                            const t = Theme.regionGuideWidth
                            const half = t / 2
                            const dx = x2 - x1
                            const dy = y2 - y1
                            const len = Math.hypot(dx, dy)
                            if (len <= 0)
                                return
                            if (Math.abs(dy) < 0.01) {
                                // Horizontal dashed line
                                const dir = dx >= 0 ? 1 : -1
                                for (let d = 0; d < len; d += step) {
                                    const seg = Math.min(dLen, len - d)
                                    const startX = dir > 0 ? x1 + d : x1 - d - seg
                                    ctx.fillRect(startX, y1 - half, seg, t)
                                }
                            } else {
                                // Vertical dashed line
                                const dir = dy >= 0 ? 1 : -1
                                for (let d = 0; d < len; d += step) {
                                    const seg = Math.min(dLen, len - d)
                                    const startY = dir > 0 ? y1 + d : y1 - d - seg
                                    ctx.fillRect(x1 - half, startY, t, seg)
                                }
                            }
                        }

                        onPaint: {
                            const ctx = getContext("2d")
                            const W = width
                            const H = height
                            ctx.clearRect(0, 0, W, H)

                            // Fill backdrop scrim
                            ctx.globalCompositeOperation = "source-over"
                            ctx.fillStyle = rgbaString(Theme.scrim, Theme.regionScrimOpacity)
                            ctx.fillRect(0, 0, W, H)

                            const active = selFrame.visible && selFrame.width >= 2 && selFrame.height >= 2
                            const rx = selFrame.x
                            const ry = selFrame.y
                            const rw = selFrame.width
                            const rh = selFrame.height
                            const cr = Math.min(Theme.regionCornerRadius, rw / 2, rh / 2)

                            if (active) {
                                // Punch smooth rounded-corner cutout out of the scrim
                                ctx.globalCompositeOperation = "destination-out"
                                ctx.fillStyle = "rgba(0, 0, 0, 1)"
                                roundedRectPath(ctx, rx, ry, rw, rh, cr)
                                ctx.fill()

                                ctx.globalCompositeOperation = "source-over"

                                // Outer segmented alignment edge guidelines in Region drag mode
                                if (RegionSelector.mode === "region") {
                                    ctx.save()
                                    ctx.fillStyle = rgbaString(Theme.primary, Theme.regionGuideOpacity * 0.85)
                                    const lx = Math.round(rx)
                                    const ex = Math.round(rx + rw)
                                    const ty = Math.round(ry)
                                    const by = Math.round(ry + rh)
                                    const dash = Theme.regionGuideDash
                                    const gap = Theme.regionGuideGap

                                    // Vertical guides extending above & below selection
                                    drawDashedLine(ctx, lx, ry, lx, 0, dash, gap)
                                    drawDashedLine(ctx, lx, ry + rh, lx, H, dash, gap)
                                    drawDashedLine(ctx, ex, ry, ex, 0, dash, gap)
                                    drawDashedLine(ctx, ex, ry + rh, ex, H, dash, gap)

                                    // Horizontal guides extending left & right of selection
                                    drawDashedLine(ctx, rx, ty, 0, ty, dash, gap)
                                    drawDashedLine(ctx, rx + rw, ty, W, ty, dash, gap)
                                    drawDashedLine(ctx, rx, by, 0, by, dash, gap)
                                    drawDashedLine(ctx, rx + rw, by, W, by, dash, gap)
                                    ctx.restore()
                                }
                            }
                        }
                    }

                    // 1b. Pure GPU segmented crosshair (zero Canvas quirks, instant frame-1 visibility)
                    Item {
                        id: crosshairGroup
                        anchors.fill: parent
                        visible: RegionSelector.mode === "region" && !overlayWin.dragging && overlayWin.cursorInScreen

                        readonly property int dashLen: Theme.regionGuideDash
                        readonly property int gapLen: Theme.regionGuideGap
                        readonly property int stepLen: Math.max(1, dashLen + gapLen)
                        readonly property color guideColor: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, Theme.regionGuideOpacity)

                        Column {
                            id: crosshairV
                            x: overlayWin.cursorX - Theme.regionGuideWidth / 2
                            y: 0
                            spacing: crosshairGroup.gapLen

                            Repeater {
                                model: Math.ceil(overlayWin.height / crosshairGroup.stepLen)
                                delegate: Rectangle {
                                    width: Theme.regionGuideWidth
                                    height: crosshairGroup.dashLen
                                    radius: Theme.regionGuideWidth / 2
                                    color: crosshairGroup.guideColor
                                }
                            }
                        }

                        Row {
                            id: crosshairH
                            x: 0
                            y: overlayWin.cursorY - Theme.regionGuideWidth / 2
                            spacing: crosshairGroup.gapLen

                            Repeater {
                                model: Math.ceil(overlayWin.width / crosshairGroup.stepLen)
                                delegate: Rectangle {
                                    width: crosshairGroup.dashLen
                                    height: Theme.regionGuideWidth
                                    radius: Theme.regionGuideWidth / 2
                                    color: crosshairGroup.guideColor
                                }
                            }
                        }

                        Rectangle {
                            width: 9
                            height: 9
                            radius: 4.5
                            x: overlayWin.cursorX - width / 2
                            y: overlayWin.cursorY - height / 2
                            color: Theme.primary
                            border.color: Theme.on_primary
                            border.width: 1.5
                        }
                    }

                    // 2. Rounded M3 selection border (springs smoothly between windows, pops in on mode switch)
                    Rectangle {
                        id: selFrame
                        visible: overlayWin.hasSelection
                        color: "transparent"
                        border.color: RegionSelector.confirming ? Theme.on_primary : Theme.primary
                        border.width: RegionSelector.confirming ? Theme.regionBorderWidth + 2 : Theme.regionBorderWidth
                        radius: Math.min(Theme.regionCornerRadius, width / 2, height / 2)
                        transformOrigin: Item.Center
                        opacity: RegionSelector.mode === "region" ? 1.0 : overlayWin.enterOpacity
                        scale: RegionSelector.confirming ? 1.018 : (RegionSelector.mode === "region" ? 1.0 : overlayWin.enterScale)

                        x: overlayWin.targetRect ? overlayWin.targetRect.x : 0
                        y: overlayWin.targetRect ? overlayWin.targetRect.y : 0
                        width: overlayWin.targetRect ? overlayWin.targetRect.width : 0
                        height: overlayWin.targetRect ? overlayWin.targetRect.height : 0

                        onXChanged: overlayCanvas.requestPaint()
                        onYChanged: overlayCanvas.requestPaint()
                        onWidthChanged: overlayCanvas.requestPaint()
                        onHeightChanged: overlayCanvas.requestPaint()
                        onVisibleChanged: overlayCanvas.requestPaint()

                        Behavior on scale {
                            enabled: RegionSelector.confirming
                            NumberAnimation {
                                duration: Theme.regionConfirmDuration
                                easing.type: Easing.OutCubic
                            }
                        }
                        Behavior on border.width {
                            NumberAnimation {
                                duration: Theme.regionConfirmDuration
                                easing.type: Easing.OutCubic
                            }
                        }
                        Behavior on border.color {
                            ColorAnimation {
                                duration: Theme.regionConfirmDuration
                                easing.type: Easing.OutCubic
                            }
                        }

                        Behavior on x {
                            enabled: overlayWin.animateSelection
                            SpringAnimation {
                                spring: 5.5
                                damping: 0.42
                                epsilon: 0.5
                            }
                        }
                        Behavior on y {
                            enabled: overlayWin.animateSelection
                            SpringAnimation {
                                spring: 5.5
                                damping: 0.42
                                epsilon: 0.5
                            }
                        }
                        Behavior on width {
                            enabled: overlayWin.animateSelection
                            SpringAnimation {
                                spring: 5.5
                                damping: 0.42
                                epsilon: 0.5
                            }
                        }
                        Behavior on height {
                            enabled: overlayWin.animateSelection
                            SpringAnimation {
                                spring: 5.5
                                damping: 0.42
                                epsilon: 0.5
                            }
                        }
                    }

                    // 3. Live dimension pill badge (W × H + optional window/monitor label)
                    Rectangle {
                        id: dimBadge
                        readonly property bool showBadge: overlayWin.hasSelection && selFrame.width >= 8 && selFrame.height >= 8
                        readonly property string sizeText: `${Math.round(selFrame.width)} × ${Math.round(selFrame.height)}`
                        readonly property string labelText: overlayWin.targetRect ? (overlayWin.targetRect.label || "") : ""

                        visible: showBadge
                        opacity: RegionSelector.mode === "region" ? 1 : overlayWin.enterOpacity
                        height: 30
                        width: badgeRow.implicitWidth + 20
                        radius: Theme.cornerFull
                        color: Theme.surfaceContainerHigh
                        border.color: Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, Theme.borderAlpha)
                        border.width: 1

                        // Position below-right of selection, flipping above if near bottom edge
                        x: {
                            const ideal = selFrame.x + selFrame.width - width
                            return Math.max(12, Math.min(overlayWin.width - width - 12, ideal))
                        }
                        y: {
                            const below = selFrame.y + selFrame.height + Theme.regionBadgeOffset
                            if (below + height + 12 <= overlayWin.height)
                                return below
                            const above = selFrame.y - height - Theme.regionBadgeOffset
                            if (above >= 12)
                                return above
                            return Math.max(12, selFrame.y + 12)
                        }

                        Row {
                            id: badgeRow
                            anchors.centerIn: parent
                            spacing: 8

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: dimBadge.sizeText
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeLabelSmall
                                font.weight: Font.Medium
                                font.features: ({
                                        tnum: 1
                                    })
                                color: Theme.on_surface
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: dimBadge.labelText.length > 0
                                text: `· ${dimBadge.labelText}`
                                elide: Text.ElideRight
                                width: Math.min(implicitWidth, 180)
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeLabelSmall
                                color: Theme.on_surface_variant
                            }
                        }
                    }

                    // 4. Full-screen pointer catcher (below the floating toolbar)
                    MouseArea {
                        id: pointerArea
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: {
                            if (RegionSelector.mode === "region")
                                return overlayWin.dragging ? Qt.CrossCursor : Qt.BlankCursor
                            return Qt.PointingHandCursor
                        }

                        onEntered: {
                            overlayWin.cursorInScreen = true
                            if (RegionSelector.mode === "window") {
                                overlayWin.updateHoveredWindow()
                                if (overlayWin.hasSelection && !overlayWin.springReady)
                                    overlayWin.triggerSelectionEnterAnim()
                            } else if (RegionSelector.mode === "screen") {
                                overlayWin.triggerSelectionEnterAnim()
                            }
                            if (RegionSelector.mode !== "region")
                                overlayCanvas.requestPaint()
                        }

                        onExited: {
                            if (!overlayWin.dragging) {
                                overlayWin.cursorInScreen = false
                                overlayWin.springReady = false
                                overlayWin.hoveredWindow = null
                                if (RegionSelector.mode !== "region")
                                    overlayCanvas.requestPaint()
                            }
                        }

                        onPositionChanged: mouse => {
                            overlayWin.cursorInScreen = true
                            overlayWin.cursorX = mouse.x
                            overlayWin.cursorY = mouse.y
                            if (RegionSelector.mode === "region" && overlayWin.dragging) {
                                overlayWin.dragCurX = mouse.x
                                overlayWin.dragCurY = mouse.y
                                overlayCanvas.requestPaint()
                            } else if (RegionSelector.mode === "window") {
                                overlayWin.updateHoveredWindow()
                                overlayCanvas.requestPaint()
                            }
                        }

                        onPressed: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                RegionSelector.cancel()
                                return
                            }
                            if (mouse.button !== Qt.LeftButton)
                                return
                            overlayWin.cursorInScreen = true
                            overlayWin.cursorX = mouse.x
                            overlayWin.cursorY = mouse.y

                            if (RegionSelector.mode === "region") {
                                overlayWin.dragging = true
                                overlayWin.dragStartX = mouse.x
                                overlayWin.dragStartY = mouse.y
                                overlayWin.dragCurX = mouse.x
                                overlayWin.dragCurY = mouse.y
                                overlayCanvas.requestPaint()
                            } else if (RegionSelector.mode === "window") {
                                overlayWin.updateHoveredWindow()
                                if (overlayWin.hoveredWindow) {
                                    const w = overlayWin.hoveredWindow
                                    RegionSelector.confirm(w.x, w.y, w.width, w.height)
                                }
                            } else if (RegionSelector.mode === "screen") {
                                RegionSelector.confirmScreen(overlayWin.modelData)
                            }
                        }

                        onReleased: mouse => {
                            if (mouse.button !== Qt.LeftButton)
                                return
                            if (RegionSelector.mode === "region" && overlayWin.dragging) {
                                const r = overlayWin.targetRect
                                if (r && r.width >= 4 && r.height >= 4)
                                    RegionSelector.confirm(overlayWin.modelData.x + r.x, overlayWin.modelData.y + r.y, r.width, r.height)
                                else {
                                    overlayWin.dragging = false
                                    RegionSelector.cancel()
                                }
                            }
                        }
                    }

                    // 5. Floating bottom-center M3 Expressive connected button group (R / W / S)
                    Item {
                        id: toolbarWrap
                        z: 10
                        visible: overlayWin.isTargetScreen
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Theme.regionToolbarBottomMargin
                        width: toolbarRow.implicitWidth
                        height: Theme.regionToolbarHeight

                        transform: Translate {
                            y: RegionSelector.shown ? 0 : 18
                            Behavior on y {
                                SpringAnimation {
                                    spring: 5.0
                                    damping: 0.48
                                    epsilon: 0.5
                                }
                            }
                        }

                        Row {
                            id: toolbarRow
                            anchors.centerIn: parent
                            spacing: 8

                            // Connected button group pill
                            Rectangle {
                                id: modeGroup
                                height: Theme.regionToolbarHeight
                                width: modeRow.implicitWidth + (Theme.regionToolbarPad * 2)
                                radius: Theme.cornerFull
                                color: Theme.surfaceContainerHigh
                                border.color: Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, Theme.borderAlpha)
                                border.width: 1

                                Behavior on width {
                                    NumberAnimation {
                                        duration: Theme.regionAnimDuration
                                        easing.type: Easing.OutCubic
                                    }
                                }

                                // Absorb clicks inside container padding so they don't hit pointerArea
                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: {}
                                }

                                Row {
                                    id: modeRow
                                    anchors.centerIn: parent
                                    spacing: Theme.regionBtnGap

                                    Repeater {
                                        model: RegionSelector.modes

                                        delegate: Rectangle {
                                            id: modeBtn
                                            required property var modelData
                                            required property int index

                                            readonly property bool isActive: RegionSelector.mode === modelData.id
                                            readonly property int count: RegionSelector.modes.length
                                            readonly property real leftR: (isActive || index === 0) ? Theme.regionBtnOuterRadius : Theme.regionBtnInnerRadius
                                            readonly property real rightR: (isActive || index === count - 1) ? Theme.regionBtnOuterRadius : Theme.regionBtnInnerRadius
                                            readonly property color fgColor: isActive ? Theme.on_primary : Theme.on_surface_variant

                                            height: Theme.regionBtnHeight
                                            width: btnContent.implicitWidth + (isActive ? 28 : 22)

                                            topLeftRadius: leftR
                                            bottomLeftRadius: leftR
                                            topRightRadius: rightR
                                            bottomRightRadius: rightR

                                            color: isActive ? Theme.primary : Theme.secondaryContainer

                                            Behavior on width {
                                                NumberAnimation {
                                                    duration: Theme.regionAnimDuration
                                                    easing.type: Easing.OutBack
                                                    easing.overshoot: 1.15
                                                }
                                            }
                                            Behavior on topLeftRadius {
                                                NumberAnimation {
                                                    duration: Theme.regionAnimDuration
                                                    easing.type: Easing.OutCubic
                                                }
                                            }
                                            Behavior on bottomLeftRadius {
                                                NumberAnimation {
                                                    duration: Theme.regionAnimDuration
                                                    easing.type: Easing.OutCubic
                                                }
                                            }
                                            Behavior on topRightRadius {
                                                NumberAnimation {
                                                    duration: Theme.regionAnimDuration
                                                    easing.type: Easing.OutCubic
                                                }
                                            }
                                            Behavior on bottomRightRadius {
                                                NumberAnimation {
                                                    duration: Theme.regionAnimDuration
                                                    easing.type: Easing.OutCubic
                                                }
                                            }
                                            Behavior on color {
                                                ColorAnimation {
                                                    duration: Theme.animFast
                                                    easing.type: Easing.OutCubic
                                                }
                                            }

                                            // M3 state layer overlay
                                            Rectangle {
                                                anchors.fill: parent
                                                topLeftRadius: parent.topLeftRadius
                                                bottomLeftRadius: parent.bottomLeftRadius
                                                topRightRadius: parent.topRightRadius
                                                bottomRightRadius: parent.bottomRightRadius
                                                color: modeBtn.fgColor
                                                opacity: btnArea.pressed ? Theme.statePressed : (btnArea.containsMouse ? Theme.stateHover : 0)

                                                Behavior on opacity {
                                                    NumberAnimation {
                                                        duration: 100
                                                        easing.type: Easing.OutCubic
                                                    }
                                                }
                                            }

                                            Row {
                                                id: btnContent
                                                anchors.centerIn: parent
                                                spacing: 7

                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: modeBtn.modelData.icon
                                                    font.family: Theme.iconFontFamily
                                                    font.pixelSize: 19
                                                    color: modeBtn.fgColor

                                                    Behavior on color {
                                                        ColorAnimation {
                                                            duration: Theme.animFast
                                                            easing.type: Easing.OutCubic
                                                        }
                                                    }
                                                }

                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: modeBtn.modelData.label
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: Theme.fontSizeLabelSmall
                                                    font.weight: modeBtn.isActive ? Font.Medium : Font.Normal
                                                    color: modeBtn.fgColor

                                                    Behavior on color {
                                                        ColorAnimation {
                                                            duration: Theme.animFast
                                                            easing.type: Easing.OutCubic
                                                        }
                                                    }
                                                }

                                                // Keybind hint badge (R / W / S)
                                                Rectangle {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: 18
                                                    height: 18
                                                    radius: 6
                                                    color: modeBtn.isActive ? Qt.rgba(Theme.on_primary.r, Theme.on_primary.g, Theme.on_primary.b, 0.18) : Qt.rgba(Theme.on_surface.r, Theme.on_surface.g, Theme.on_surface.b, 0.10)

                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: modeBtn.modelData.key
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: 11
                                                        font.weight: Font.Medium
                                                        color: modeBtn.fgColor
                                                    }
                                                }
                                            }

                                            MouseArea {
                                                id: btnArea
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: RegionSelector.setMode(modeBtn.modelData.id)
                                            }
                                        }
                                    }
                                }
                            }

                            // Compact Cancel (Esc) button pill
                            Rectangle {
                                id: cancelBtn
                                height: Theme.regionToolbarHeight
                                width: cancelContent.implicitWidth + 24
                                radius: Theme.cornerFull
                                color: Theme.surfaceContainerHigh
                                border.color: Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, Theme.borderAlpha)
                                border.width: 1

                                Rectangle {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    color: Theme.on_surface
                                    opacity: cancelArea.pressed ? Theme.statePressed : (cancelArea.containsMouse ? Theme.stateHover : 0)

                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: 100
                                            easing.type: Easing.OutCubic
                                        }
                                    }
                                }

                                Row {
                                    id: cancelContent
                                    anchors.centerIn: parent
                                    spacing: 6

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "close"
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: 18
                                        color: Theme.on_surface_variant
                                    }

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Esc"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeLabelSmall
                                        color: Theme.on_surface_variant
                                    }
                                }

                                MouseArea {
                                    id: cancelArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: RegionSelector.cancel()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
