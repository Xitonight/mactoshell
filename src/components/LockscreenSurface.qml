import QtQuick
import QtQuick.Effects
import ".."

// Shared minimalist two-stage M3 Expressive lockscreen UI.
// Rendered inside both WlSessionLockSurface (real lock) and PanelWindow (non-locking preview).
Item {
    id: root

    required property bool isPrimaryScreen
    property bool isPreview: false

    readonly property bool isInputStage: Lockscreen.stage === "input" && root.isPrimaryScreen
    readonly property bool isVerifying: Lockscreen.authState === "verifying"
    readonly property bool isError: Lockscreen.authState === "error"
    readonly property bool isUnlocked: Lockscreen.authState === "unlocked"
    readonly property bool showInputPill: isInputStage && !isUnlocked

    // Entrance/exit fade for preview & unlock transition (start at 1 so WlSessionLock handoff never drops to 0)
    property real contentOpacity: 1

    Component.onCompleted: keyCatcher.forceActiveFocus()

    onIsUnlockedChanged: {
        if (isUnlocked) {
            unlockBounce.restart()
            unlockFadeDelayTimer.restart()
        } else {
            unlockFadeDelayTimer.stop()
            contentOpacity = 1
        }
    }

    // Hold hero visible briefly so the lock -> lock_open transition reads clearly before fading out
    Timer {
        id: unlockFadeDelayTimer
        interval: 280
        repeat: false
        onTriggered: {
            if (root.isUnlocked)
                root.contentOpacity = 0
        }
    }

    // Track focus properly when switching between Stage 1 and Stage 2
    onIsInputStageChanged: {
        if (isInputStage) {
            if (root.showInputPill) {
                passwordInput.forceActiveFocus()
                passwordInput.cursorPosition = passwordInput.text.length
            }
        } else {
            passwordInput.text = ""
            keyCatcher.forceActiveFocus()
        }
    }

    Connections {
        target: Lockscreen
        function onClearPasswordRequested() {
            passwordInput.text = ""
        }
        function onErrorCountChanged() {
            if (root.isPrimaryScreen && Lockscreen.errorCount > 0)
                shakeAnim.restart()
        }
    }

    function isModifierKey(key) {
        return key === Qt.Key_Shift || key === Qt.Key_Control || key === Qt.Key_Alt || key === Qt.Key_AltGr || key === Qt.Key_Meta || key === Qt.Key_Super_L || key === Qt.Key_Super_R || key === Qt.Key_CapsLock || key === Qt.Key_NumLock || key === Qt.Key_ScrollLock
    }

    function isPrintableKey(event) {
        if (!event.text || event.text.length === 0)
            return false
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
            return false
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Escape || event.key === Qt.Key_Backspace || event.key === Qt.Key_Delete || event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)
            return false
        return true
    }

    function submitCurrentPassword() {
        if (root.isVerifying || root.isUnlocked)
            return
        Lockscreen.submit(passwordInput.text)
    }

    // --- Keyboard Capture (Stage 1: wake and immediately buffer printable first key) ---
    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: !root.showInputPill

        Keys.onPressed: event => {
            if (root.isUnlocked) {
                event.accepted = true
                return
            }
            if (root.isModifierKey(event.key)) {
                event.accepted = true
                return
            }
            if (!root.isInputStage) {
                Lockscreen.enterInputStage()
                if (root.isPrintableKey(event)) {
                    passwordInput.text += event.text
                }
                if (root.showInputPill) {
                    passwordInput.forceActiveFocus()
                    passwordInput.cursorPosition = passwordInput.text.length
                }
                event.accepted = true
                return
            }
            // Safety net: if a key arrives before passwordInput gains focus, forward it directly
            if (root.showInputPill && !root.isVerifying) {
                if (event.key === Qt.Key_Escape) {
                    Lockscreen.returnToIdleStage()
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    root.submitCurrentPassword()
                } else if (event.key === Qt.Key_Backspace) {
                    if (passwordInput.text.length > 0)
                        passwordInput.text = passwordInput.text.slice(0, -1)
                } else if (root.isPrintableKey(event)) {
                    passwordInput.text += event.text
                }
                passwordInput.forceActiveFocus()
                passwordInput.cursorPosition = passwordInput.text.length
                event.accepted = true
            }
        }
    }

    // --- Backdrop (shared cached Wallpaper image + M3 scrim) ---
    Rectangle {
        anchors.fill: parent
        color: Theme.surfaceContainerLowest
    }

    Image {
        id: backdropImage
        anchors.fill: parent
        source: Wallpaper.imageUrl
        fillMode: Image.PreserveAspectCrop
        // Synchronous load from QML's image cache (already decoded by Background.qml)
        // prevents a blank/black frame on WlSessionLockSurface creation.
        asynchronous: false
        cache: true
        smooth: true
        visible: Wallpaper.imageUrl !== ""
        opacity: root.isUnlocked ? 0.25 : 1

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.effectsSlowDuration
                easing.type: Easing.OutCubic
            }
        }
    }

    // Real full-quality Gaussian blur on the static wallpaper backdrop (MultiEffect, blurMax: 64).
    // live: false avoids re-rendering the source texture every frame while idle;
    // hideSource: true keeps the sharp wallpaper hidden so it never peeks through on unlock.
    ShaderEffectSource {
        id: backdropShaderSource
        anchors.fill: parent
        sourceItem: Wallpaper.imageUrl !== "" ? backdropImage : null
        live: false
        hideSource: true
        visible: false
        smooth: true
    }

    MultiEffect {
        anchors.fill: parent
        source: Wallpaper.imageUrl !== "" ? backdropShaderSource : null
        visible: source !== null
        blurEnabled: visible
        blur: 1.0
        blurMax: 64
        saturation: -0.10
        autoPaddingEnabled: false
        scale: 1.03
        opacity: root.isUnlocked ? 0.25 : 1

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.effectsSlowDuration
                easing.type: Easing.OutCubic
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.scrim
        opacity: root.isUnlocked ? 0.15 : (Wallpaper.imageUrl !== "" ? Theme.lockBackdropDim : 0.0)

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.effectsSlowDuration
                easing.type: Easing.OutCubic
            }
        }
    }

    // Full-surface click handler: wakes Stage 2 on Stage 1, resets inactivity on Stage 2
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: {
            if (root.isUnlocked)
                return
            if (!root.isInputStage) {
                Lockscreen.enterInputStage()
            } else {
                Lockscreen.bumpInactivity()
                if (root.showInputPill)
                    passwordInput.forceActiveFocus()
            }
        }
    }

    // --- Subtle Preview Badge (non-locking preview mode only) ---
    Rectangle {
        visible: root.isPreview
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.margins: 24
        height: 32
        width: previewRow.implicitWidth + 24
        radius: height / 2
        color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.82)
        border.width: 1
        border.color: Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, 0.5)

        Row {
            id: previewRow
            anchors.centerIn: parent
            spacing: 8

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "visibility"
                font.family: Theme.iconFontFamily
                font.pixelSize: 16
                color: Theme.primary
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Preview"
                font.family: Theme.displayFontFamily
                font.pixelSize: 13
                font.weight: Font.Medium
                color: Theme.on_surface
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: Lockscreen.hidePreview()
        }
    }

    // --- Subtle Battery Readout (auto-hides on desktops) ---
    Row {
        visible: Lockscreen.hasBattery
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 28
        spacing: 6
        opacity: root.contentOpacity * 0.85

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.effectsDefaultDuration
                easing.type: Easing.OutCubic
            }
        }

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

    // --- Main Centered Stack (Lock Icon + Stacked Clock + Date) ---
    Item {
        id: centerHero
        anchors.centerIn: parent
        width: clockColumn.implicitWidth
        height: clockColumn.implicitHeight
        opacity: root.contentOpacity

        property real targetY: (root.showInputPill && Lockscreen.shiftClockOnInput) ? Theme.lockClockShiftY : 0
        property real targetScale: (root.showInputPill && Lockscreen.shiftClockOnInput) ? Theme.lockClockActiveScale : (root.isUnlocked ? 1.06 : 1.0)

        transform: Translate {
            y: centerHero.targetY
            Behavior on y {
                SpringAnimation {
                    spring: 3.8
                    damping: 0.34
                    epsilon: 0.25
                }
            }
        }

        scale: centerHero.targetScale
        Behavior on scale {
            SpringAnimation {
                spring: 3.8
                damping: 0.34
                epsilon: 0.002
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.effectsSlowDuration
                easing.type: Easing.OutCubic
            }
        }

        Column {
            id: clockColumn
            anchors.centerIn: parent
            spacing: 12

            // Top Material Symbols Lock Icon (bare vs M3 container toggleable)
            Item {
                id: lockIconWrap
                anchors.horizontalCenter: parent.horizontalCenter
                width: Theme.lockIconContainerSize
                height: Theme.lockIconContainerSize

                property real bounceScale: 1.0
                scale: bounceScale

                SequentialAnimation {
                    id: unlockBounce
                    NumberAnimation {
                        target: lockIconWrap
                        property: "bounceScale"
                        to: 1.18
                        duration: 130
                        easing.type: Easing.OutCubic
                    }
                    SpringAnimation {
                        target: lockIconWrap
                        property: "bounceScale"
                        to: 1.0
                        spring: 5.5
                        damping: 0.32
                        epsilon: 0.002
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    visible: Lockscreen.lockIconContained
                    radius: root.isUnlocked ? Theme.cornerLg : height / 2
                    color: root.isUnlocked ? Theme.primaryContainer : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.78)
                    border.width: 1
                    border.color: root.isUnlocked ? Theme.primary : Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, 0.4)

                    Behavior on radius {
                        SpringAnimation {
                            spring: 5.0
                            damping: 0.35
                            epsilon: 0.2
                        }
                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.effectsFastDuration
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                // Closed lock icon (rotates & shrinks out on unlock)
                Text {
                    anchors.centerIn: parent
                    text: "lock"
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.lockIconSize
                    font.weight: Font.Medium
                    color: Lockscreen.accentClock ? Theme.primary : Theme.on_surface
                    opacity: root.isUnlocked ? 0 : 1
                    scale: root.isUnlocked ? 0.55 : 1.0
                    rotation: root.isUnlocked ? -14 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.effectsFastDuration
                            easing.type: Easing.OutCubic
                        }
                    }

                    Behavior on scale {
                        SpringAnimation {
                            spring: 5.5
                            damping: 0.34
                            epsilon: 0.002
                        }
                    }

                    Behavior on rotation {
                        SpringAnimation {
                            spring: 5.5
                            damping: 0.34
                            epsilon: 0.1
                        }
                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.effectsFastDuration
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                // Open lock icon (pops, un-tilts, and springs in on unlock)
                Text {
                    anchors.centerIn: parent
                    text: "lock_open"
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.lockIconSize
                    font.weight: Font.Medium
                    color: Lockscreen.lockIconContained ? Theme.on_primary_container : Theme.primary
                    opacity: root.isUnlocked ? 1 : 0
                    scale: root.isUnlocked ? 1.0 : 0.55
                    rotation: root.isUnlocked ? 0 : 14

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.effectsFastDuration
                            easing.type: Easing.OutCubic
                        }
                    }

                    Behavior on scale {
                        SpringAnimation {
                            spring: 5.5
                            damping: 0.30
                            epsilon: 0.002
                        }
                    }

                    Behavior on rotation {
                        SpringAnimation {
                            spring: 5.5
                            damping: 0.30
                            epsilon: 0.1
                        }
                    }
                }
            }

            // Stacked Vertical 24h Clock (Google Sans Flex Bold, tight glyph-measured rows)
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.lockClockRowGap

                FontMetrics {
                    id: clockFontMetrics
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.lockClockSize
                    font.weight: Font.Bold
                }

                TextMetrics {
                    id: clockTextMetrics
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.lockClockSize
                    font.weight: Font.Bold
                    text: "00"
                }

                readonly property real inkHeight: Math.max(1, Math.ceil(clockTextMetrics.tightBoundingRect.height))
                readonly property real inkTopOffset: -(clockFontMetrics.ascent + clockTextMetrics.tightBoundingRect.y)

                Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: hourText.implicitWidth
                    height: parent.inkHeight

                    Text {
                        id: hourText
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: parent.parent.inkTopOffset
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

                        Behavior on color {
                            ColorAnimation {
                                duration: Theme.effectsDefaultDuration
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }

                Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: minuteText.implicitWidth
                    height: parent.inkHeight

                    Text {
                        id: minuteText
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: parent.parent.inkTopOffset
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

                        Behavior on color {
                            ColorAnimation {
                                duration: Theme.effectsDefaultDuration
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }
            }

            // Date: <abbreviated day>, <abbreviated month> <day number>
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

    // --- Stage 2: M3 Expressive Password Pill (active monitor only) ---
    Item {
        id: inputStageContainer
        visible: root.isPrimaryScreen
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: Lockscreen.shiftClockOnInput ? 186 : 234
        width: Theme.lockInputWidth
        height: Theme.lockInputHeight + 84

        opacity: root.showInputPill ? 1 : 0
        scale: root.showInputPill ? 1.0 : 0.90

        property real revealOffsetY: root.showInputPill ? 0 : 28
        property real shakeOffsetX: 0

        transform: Translate {
            x: inputStageContainer.shakeOffsetX
            y: inputStageContainer.revealOffsetY
        }

        Behavior on anchors.verticalCenterOffset {
            SpringAnimation {
                spring: 3.8
                damping: 0.34
                epsilon: 0.25
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.effectsDefaultDuration
                easing.type: Easing.OutCubic
            }
        }

        Behavior on scale {
            SpringAnimation {
                spring: 4.0
                damping: 0.32
                epsilon: 0.002
            }
        }

        Behavior on revealOffsetY {
            SpringAnimation {
                spring: 3.8
                damping: 0.34
                epsilon: 0.25
            }
        }

        // Crisp M3 horizontal shake on wrong password
        SequentialAnimation {
            id: shakeAnim
            NumberAnimation {
                target: inputStageContainer
                property: "shakeOffsetX"
                to: -14
                duration: 55
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: inputStageContainer
                property: "shakeOffsetX"
                to: 12
                duration: 65
                easing.type: Easing.InOutCubic
            }
            NumberAnimation {
                target: inputStageContainer
                property: "shakeOffsetX"
                to: -8
                duration: 60
                easing.type: Easing.InOutCubic
            }
            NumberAnimation {
                target: inputStageContainer
                property: "shakeOffsetX"
                to: 5
                duration: 55
                easing.type: Easing.InOutCubic
            }
            NumberAnimation {
                target: inputStageContainer
                property: "shakeOffsetX"
                to: 0
                duration: 65
                easing.type: Easing.OutCubic
            }
        }

        // Rounded M3 Expressive Password Pill (borderless tonal surface)
        Rectangle {
            id: inputPill
            width: Theme.lockInputWidth
            height: Theme.lockInputHeight
            radius: height / 2
            color: root.isError ? Qt.rgba(Theme.errorContainer.r, Theme.errorContainer.g, Theme.errorContainer.b, 0.92) : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.90)
            border.width: 0

            Behavior on color {
                ColorAnimation {
                    duration: Theme.effectsFastDuration
                    easing.type: Easing.OutCubic
                }
            }

            // Placeholder text
            Text {
                anchors.left: parent.left
                anchors.leftMargin: 26
                anchors.verticalCenter: parent.verticalCenter
                text: "Password"
                font.family: Theme.displayFontFamily
                font.pixelSize: 17
                font.weight: Font.Normal
                color: root.isError ? Theme.on_error_container : Theme.on_surface_variant
                opacity: (passwordInput.text.length === 0 && !root.isVerifying) ? 0.75 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.effectsFastDuration
                        easing.type: Easing.OutCubic
                    }
                }
            }

            // Persistent model with per-dot uid so typing & deleting animate ONLY the affected dot (never race-conditions)
            ListModel {
                id: dotsModel
            }

            function removeDotByUid(targetUid) {
                for (let i = 0; i < dotsModel.count; i++) {
                    if (dotsModel.get(i).uid === targetUid) {
                        dotsModel.remove(i)
                        return
                    }
                }
            }

            function liveDotCount() {
                let n = 0
                for (let i = 0; i < dotsModel.count; i++) {
                    if (!dotsModel.get(i).removing)
                        n++
                }
                return n
            }

            function syncDots(targetLen) {
                let live = inputPill.liveDotCount()
                while (live < targetLen) {
                    dotsModel.append({
                        "uid": passwordInput.nextDotId++,
                        "removing": false
                    })
                    live++
                }
                while (live > targetLen) {
                    // Mark the last non-removing dot to shrink out smoothly
                    for (let i = dotsModel.count - 1; i >= 0; i--) {
                        if (!dotsModel.get(i).removing) {
                            dotsModel.setProperty(i, "removing", true)
                            break
                        }
                    }
                    live--
                }
            }

            // Animated M3 Expressive Password Dots (full pill width, generous padding + soft left edge fade)
            Item {
                id: dotsViewport
                anchors.left: parent.left
                anchors.leftMargin: 18
                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                height: Theme.lockInputHeight
                clip: true

                Row {
                    id: dotsRow
                    anchors.verticalCenter: parent.verticalCenter
                    readonly property real padX: 8
                    // Keep newest dot cleanly padded on both sides (6-8px overshoot headroom)
                    x: (width + padX * 2) > dotsViewport.width ? dotsViewport.width - width - padX : padX
                    spacing: Theme.lockDotGap

                    Behavior on x {
                        SpringAnimation {
                            spring: 4.5
                            damping: 0.36
                            epsilon: 0.25
                        }
                    }

                    Repeater {
                        model: dotsModel

                        Rectangle {
                            id: dotItem
                            required property int uid
                            required property bool removing

                            width: Theme.lockDotSize
                            height: Theme.lockDotSize
                            property bool landed: false

                            radius: (landed && !removing) ? height / 2 : Theme.cornerXs
                            scale: removing ? 0.0 : (landed ? 1.0 : 0.15)
                            opacity: removing ? 0.0 : 1.0
                            color: root.isError ? Theme.on_error_container : ((landed && !removing) ? Theme.on_surface : Theme.primary)

                            Component.onCompleted: landed = true

                            Timer {
                                interval: 150
                                running: dotItem.removing
                                repeat: false
                                onTriggered: inputPill.removeDotByUid(dotItem.uid)
                            }

                            Behavior on scale {
                                SpringAnimation {
                                    spring: 6.2
                                    damping: 0.28
                                    epsilon: 0.002
                                }
                            }

                            Behavior on opacity {
                                NumberAnimation {
                                    duration: 130
                                    easing.type: Easing.OutCubic
                                }
                            }

                            Behavior on radius {
                                SpringAnimation {
                                    spring: 4.8
                                    damping: 0.34
                                    epsilon: 0.15
                                }
                            }

                            Behavior on color {
                                ColorAnimation {
                                    duration: 240
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }
                    }
                }

                // Soft left fade when scrolled so dots melt smoothly into the rounded pill instead of clipping flat
                Rectangle {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    height: Theme.lockDotSize + 16
                    width: 24
                    opacity: dotsRow.x < dotsRow.padX - 1 ? 1 : 0
                    visible: opacity > 0.01
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop {
                            position: 0.0
                            color: inputPill.color
                        }
                        GradientStop {
                            position: 1.0
                            color: "transparent"
                        }
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.effectsFastDuration
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }

            // Hidden real TextInput for native keyboard handling, IME, paste, backspace, Enter, Escape
            TextInput {
                id: passwordInput
                property int nextDotId: 1
                anchors.left: parent.left
                anchors.leftMargin: 26
                anchors.right: parent.right
                anchors.rightMargin: 26
                anchors.verticalCenter: parent.verticalCenter
                enabled: root.showInputPill && !root.isVerifying
                echoMode: TextInput.Password
                opacity: 0
                cursorVisible: false
                clip: true

                onTextChanged: {
                    inputPill.syncDots(text.length)
                    if (root.isInputStage)
                        Lockscreen.bumpInactivity()
                }

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        Lockscreen.returnToIdleStage()
                        event.accepted = true
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        root.submitCurrentPassword()
                        event.accepted = true
                    } else if (!root.isModifierKey(event.key)) {
                        Lockscreen.bumpInactivity()
                    }
                }
            }
        }

        // M3 Expressive 7-shape morphing loading indicator below the input bar (runs only while verifying)
        M3LoadingIndicator {
            anchors.top: inputPill.bottom
            anchors.topMargin: 20
            anchors.horizontalCenter: parent.horizontalCenter
            active: root.isVerifying
            contained: true
            size: Theme.lockLoadingSize
            indicatorSize: 36
            scale: root.isVerifying ? 1.0 : 0.72
            opacity: root.isVerifying ? 1 : 0
            visible: opacity > 0.01

            Behavior on scale {
                SpringAnimation {
                    spring: 4.5
                    damping: 0.34
                    epsilon: 0.002
                }
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.effectsFastDuration
                    easing.type: Easing.OutCubic
                }
            }
        }

        // Brief error label ("Try again")
        Text {
            anchors.top: inputPill.bottom
            anchors.topMargin: 14
            anchors.horizontalCenter: parent.horizontalCenter
            text: Lockscreen.errorMessage
            font.family: Theme.displayFontFamily
            font.pixelSize: 13
            font.weight: Font.Medium
            color: Theme.error
            opacity: (root.isError && Lockscreen.errorMessage.length > 0) ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.effectsDefaultDuration
                    easing.type: Easing.OutCubic
                }
            }
        }
    }
}
