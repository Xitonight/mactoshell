import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import ".."

// Material Design 3 Expressive / Pixel-style floating WhichKey sheet
Scope {
    Variants {
        model: Quickshell.screens

        // qmllint disable uncreatable-type
        PanelWindow {
            id: wkWindow
            required property var modelData
            screen: modelData

            readonly property string focusedMonitorName: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
            property string targetMonitorName: ""
            readonly property bool isTargetScreen: {
                const target = targetMonitorName.length > 0 ? targetMonitorName : focusedMonitorName
                if (target.length > 0)
                    return modelData.name === target
                return Quickshell.screens.length > 0 && modelData === Quickshell.screens[0]
            }

            readonly property bool activeOnScreen: WhichKey.shown && isTargetScreen
            readonly property bool shouldRender: activeOnScreen || (isTargetScreen && cardWrap.opacity > 0.01)

            Connections {
                target: WhichKey
                function onShownChanged() {
                    if (WhichKey.shown) {
                        Hyprland.refreshMonitors()
                        wkWindow.targetMonitorName = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
                        if (wkWindow.activeOnScreen) {
                            Qt.callLater(() => keyScope.forceActiveFocus())
                        }
                    }
                }
            }

            visible: shouldRender
            color: "transparent"

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-whichkey"
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: activeOnScreen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            onVisibleChanged: {
                if (visible && activeOnScreen) {
                    Qt.callLater(() => keyScope.forceActiveFocus())
                } else if (!visible && !WhichKey.shown) {
                    wkWindow.targetMonitorName = ""
                }
            }

            onActiveOnScreenChanged: {
                if (activeOnScreen) {
                    Qt.callLater(() => keyScope.forceActiveFocus())
                }
            }

            Connections {
                target: WhichKey
                function onNavSerialChanged() {
                    if (!wkWindow.activeOnScreen || WhichKey.navDirection === 0)
                        return
                    navSlide.x = WhichKey.navDirection > 0 ? 16 : -16
                    contentWrap.opacity = 0.3
                    navAnim.restart()
                }
            }

            Item {
                id: keyScope
                anchors.fill: parent
                focus: true

                Keys.onPressed: event => {
                    WhichKey.handleKeyEvent(event)
                }

                Keys.onReleased: event => {
                    WhichKey.handleKeyReleaseEvent(event)
                }

                // Optional scrim (off by default for bottom-right corner sheet)
                Rectangle {
                    id: scrim
                    anchors.fill: parent
                    color: Theme.scrim
                    opacity: (wkWindow.activeOnScreen && WhichKey.scrimEnabled) ? Theme.whichKeyScrimOpacity : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.effectsDefaultDuration
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                // Click-outside catcher
                MouseArea {
                    anchors.fill: parent
                    enabled: wkWindow.activeOnScreen
                    onClicked: WhichKey.close()
                }

                // Floating sheet wrapper anchored to configured corner/position
                Item {
                    id: cardWrap

                    readonly property int maxAllowedWidth: Math.min(Theme.whichKeyMaxWidth, Math.max(300, wkWindow.width - Theme.whichKeyMargin * 2))
                    readonly property int maxAllowedHeight: Math.min(Theme.whichKeyMaxHeight, Math.max(180, wkWindow.height - Theme.whichKeyMargin * 2))
                    readonly property int minCardWidth: (WhichKey.currentItems.length === 0 || WhichKey.configError.length > 0) ? 360 : 300
                    readonly property int desiredGridWidth: WhichKey.effectiveColumns * Theme.whichKeyColumnWidth + Math.max(0, WhichKey.effectiveColumns - 1) * Theme.whichKeyGap
                    readonly property int desiredWidth: Math.min(maxAllowedWidth, Math.max(minCardWidth, desiredGridWidth + 32))

                    width: desiredWidth
                    height: Math.min(maxAllowedHeight, cardCol.implicitHeight + 32)

                    transformOrigin: {
                        if (WhichKey.position === "bottom-right")
                            return Item.BottomRight
                        if (WhichKey.position === "bottom-center")
                            return Item.Bottom
                        if (WhichKey.position === "top-center")
                            return Item.Top
                        return Item.Center
                    }

                    Behavior on width {
                        SpringAnimation {
                            spring: 4.8
                            damping: 0.44
                            epsilon: 0.5
                        }
                    }

                    Behavior on height {
                        SpringAnimation {
                            spring: 4.8
                            damping: 0.44
                            epsilon: 0.5
                        }
                    }

                    anchors.horizontalCenter: WhichKey.position === "bottom-right" ? undefined : parent.horizontalCenter
                    anchors.right: WhichKey.position === "bottom-right" ? parent.right : undefined
                    anchors.rightMargin: WhichKey.position === "bottom-right" ? Theme.whichKeyMargin : 0

                    anchors.verticalCenter: WhichKey.position === "center" ? parent.verticalCenter : undefined
                    anchors.top: WhichKey.position === "top-center" ? parent.top : undefined
                    anchors.topMargin: WhichKey.position === "top-center" ? Theme.barHeight + 20 : 0
                    anchors.bottom: (WhichKey.position === "bottom-center" || WhichKey.position === "bottom-right") ? parent.bottom : undefined
                    anchors.bottomMargin: (WhichKey.position === "bottom-center" || WhichKey.position === "bottom-right") ? Theme.whichKeyMargin : 0

                    opacity: wkWindow.activeOnScreen ? 1 : 0
                    scale: wkWindow.activeOnScreen ? 1.0 : 0.94

                    transform: Translate {
                        id: cardSlide
                        y: wkWindow.activeOnScreen ? 0 : (WhichKey.position === "top-center" ? -14 : 18)

                        Behavior on y {
                            SpringAnimation {
                                spring: 5.0
                                damping: 0.40
                                epsilon: 0.25
                            }
                        }
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: wkWindow.activeOnScreen ? Theme.effectsFastDuration : 120
                            easing.type: Easing.OutCubic
                        }
                    }

                    Behavior on scale {
                        SpringAnimation {
                            spring: 5.0
                            damping: 0.38
                            epsilon: 0.002
                        }
                    }

                    // Soft Pixel-style ambient elevation shadow
                    Rectangle {
                        anchors.fill: card
                        anchors.topMargin: 4
                        anchors.leftMargin: -1
                        anchors.rightMargin: -1
                        anchors.bottomMargin: -6
                        radius: card.radius + 2
                        color: Theme.shadow
                        opacity: 0.28
                    }

                    // Swallow clicks inside the sheet
                    MouseArea {
                        anchors.fill: card
                        onClicked: {}
                    }

                    // Main borderless M3 Expressive surfaceContainer sheet
                    Rectangle {
                        id: card
                        anchors.fill: parent
                        radius: Theme.cornerXl
                        color: Theme.surfaceContainer
                        clip: true

                        Behavior on color {
                            ColorAnimation {
                                duration: Theme.animColor
                                easing.type: Easing.OutCubic
                            }
                        }

                        ColumnLayout {
                            id: cardCol
                            anchors.fill: parent
                            anchors.margins: 16
                            spacing: 12

                            // --- Minimal Pixel / M3 Header ---
                            RowLayout {
                                Layout.fillWidth: true
                                Layout.leftMargin: 4
                                Layout.rightMargin: 2
                                spacing: 8

                                // Circular back button (only when inside a submenu)
                                Rectangle {
                                    visible: WhichKey.canGoBack
                                    Layout.preferredWidth: 30
                                    Layout.preferredHeight: 30
                                    radius: Theme.cornerFull
                                    color: backMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: Theme.animFast
                                            easing.type: Easing.OutCubic
                                        }
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        text: "arrow_back"
                                        color: Theme.on_surface
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: 18
                                    }

                                    MouseArea {
                                        id: backMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: WhichKey.goBack()
                                    }
                                }

                                // Optional icon (only shown when explicitly set in config/submenu)
                                Text {
                                    visible: WhichKey.currentNode && typeof WhichKey.currentNode.icon === "string" && WhichKey.currentNode.icon.length > 0
                                    text: (WhichKey.currentNode && WhichKey.currentNode.icon) ? WhichKey.currentNode.icon : ""
                                    color: Theme.primary
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: 20
                                }

                                // Clean title & clickable breadcrumbs
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 4

                                    Repeater {
                                        model: WhichKey.stack.length > 0 ? WhichKey.stack : [
                                            {
                                                title: WhichKey.config.title || "Shortcuts"
                                            }
                                        ]

                                        delegate: RowLayout {
                                            required property var modelData
                                            required property int index
                                            readonly property bool isLast: index === Math.max(0, WhichKey.stack.length - 1)
                                            spacing: 4

                                            Text {
                                                visible: index > 0
                                                text: "chevron_right"
                                                color: Theme.outline
                                                font.family: Theme.iconFontFamily
                                                font.pixelSize: 16
                                            }

                                            Text {
                                                text: modelData.title || "Menu"
                                                color: isLast ? Theme.on_surface : (crumbMouse.containsMouse ? Theme.primary : Theme.on_surface_variant)
                                                font.family: isLast ? Theme.displayFontFamily : Theme.fontFamily
                                                font.pixelSize: isLast ? 18 : 14
                                                font.weight: isLast ? Font.Medium : Font.Normal

                                                Behavior on color {
                                                    ColorAnimation {
                                                        duration: Theme.animFast
                                                        easing.type: Easing.OutCubic
                                                    }
                                                }

                                                MouseArea {
                                                    id: crumbMouse
                                                    anchors.fill: parent
                                                    enabled: !isLast
                                                    hoverEnabled: !isLast
                                                    cursorShape: isLast ? Qt.ArrowCursor : Qt.PointingHandCursor
                                                    onClicked: WhichKey.jumpToDepth(index)
                                                }
                                            }
                                        }
                                    }

                                    Item {
                                        Layout.fillWidth: true
                                    }
                                }

                                // Circular M3 close button
                                Rectangle {
                                    Layout.preferredWidth: 30
                                    Layout.preferredHeight: 30
                                    radius: Theme.cornerFull
                                    color: closeMouse.containsMouse ? Theme.surfaceContainerHighest : "transparent"

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: Theme.animFast
                                            easing.type: Easing.OutCubic
                                        }
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        text: "close"
                                        color: Theme.on_surface_variant
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: 18
                                    }

                                    MouseArea {
                                        id: closeMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: WhichKey.close()
                                    }
                                }
                            }

                            // --- Animated Content Area ---
                            Item {
                                id: contentWrap
                                Layout.fillWidth: true
                                implicitHeight: contentCol.implicitHeight

                                transform: Translate {
                                    id: navSlide
                                    x: 0
                                }

                                ParallelAnimation {
                                    id: navAnim
                                    NumberAnimation {
                                        target: navSlide
                                        property: "x"
                                        to: 0
                                        duration: Theme.effectsDefaultDuration
                                        easing.type: Easing.OutCubic
                                    }
                                    NumberAnimation {
                                        target: contentWrap
                                        property: "opacity"
                                        to: 1
                                        duration: Theme.effectsFastDuration
                                        easing.type: Easing.OutCubic
                                    }
                                }

                                ColumnLayout {
                                    id: contentCol
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    spacing: 8

                                    // Config error banner
                                    Rectangle {
                                        visible: WhichKey.configError.length > 0
                                        Layout.fillWidth: true
                                        implicitHeight: errRow.implicitHeight + 16
                                        radius: Theme.cornerLg
                                        color: Theme.errorContainer

                                        RowLayout {
                                            id: errRow
                                            anchors.fill: parent
                                            anchors.margins: 12
                                            spacing: 10

                                            Text {
                                                text: "error"
                                                color: Theme.on_error_container
                                                font.family: Theme.iconFontFamily
                                                font.pixelSize: 18
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: WhichKey.configError
                                                color: Theme.on_error_container
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSizeLabelSmall
                                                wrapMode: Text.WordWrap
                                            }
                                        }
                                    }

                                    // Empty state
                                    ColumnLayout {
                                        visible: WhichKey.currentItems.length === 0 && WhichKey.configError.length === 0
                                        Layout.fillWidth: true
                                        Layout.topMargin: 10
                                        Layout.bottomMargin: 10
                                        spacing: 6

                                        Text {
                                            Layout.fillWidth: true
                                            horizontalAlignment: Text.AlignHCenter
                                            text: "keyboard"
                                            color: Theme.outline
                                            font.family: Theme.iconFontFamily
                                            font.pixelSize: 28
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            horizontalAlignment: Text.AlignHCenter
                                            wrapMode: Text.WordWrap
                                            text: WhichKey.hasConfigFile ? "No shortcuts in this menu" : "No WhichKey config found"
                                            color: Theme.on_surface
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeLabelMedium
                                            font.weight: Font.Medium
                                        }

                                        Text {
                                            visible: !WhichKey.hasConfigFile
                                            Layout.fillWidth: true
                                            text: "Set programs.mactoshell.whichKey.settings or create ~/.config/mactoshell/whichkey.json"
                                            color: Theme.on_surface_variant
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeLabelSmall
                                            horizontalAlignment: Text.AlignHCenter
                                            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                                        }
                                    }

                                    // Borderless Pixel / M3 Expressive tonal tile grid
                                    GridLayout {
                                        id: itemGrid
                                        visible: WhichKey.currentItems.length > 0
                                        Layout.fillWidth: true
                                        columns: WhichKey.effectiveColumns
                                        columnSpacing: Theme.whichKeyGap
                                        rowSpacing: Theme.whichKeyGap

                                        Repeater {
                                            model: WhichKey.currentItems

                                            delegate: Rectangle {
                                                id: tile
                                                required property var modelData

                                                readonly property bool isSubmenu: Array.isArray(modelData.submenu)
                                                readonly property bool isDanger: modelData.danger === true
                                                readonly property bool isKeepOpen: modelData.keepOpen === true
                                                readonly property bool isActivated: WhichKey.activeKey.length > 0 && String(modelData.key || "") === WhichKey.activeKey
                                                readonly property string iconName: typeof modelData.icon === "string" ? modelData.icon : ""

                                                Layout.fillWidth: true
                                                Layout.preferredHeight: Theme.whichKeyTileHeight
                                                radius: isActivated ? Math.round(Theme.whichKeyTileHeight / 2) : Theme.cornerLg

                                                color: {
                                                    if (isActivated)
                                                        return isDanger ? Theme.errorContainer : (isSubmenu ? Theme.primaryContainer : Theme.secondaryContainer)
                                                    if (tileMouse.containsMouse)
                                                        return Theme.surfaceContainerHighest
                                                    return Theme.surfaceContainerHigh
                                                }

                                                scale: isActivated ? 0.96 : (tileMouse.pressed ? 0.98 : 1.0)

                                                Behavior on radius {
                                                    NumberAnimation {
                                                        duration: 120
                                                        easing.type: Easing.OutCubic
                                                    }
                                                }

                                                Behavior on scale {
                                                    SpringAnimation {
                                                        spring: 6.5
                                                        damping: 0.42
                                                        epsilon: 0.002
                                                    }
                                                }

                                                Behavior on color {
                                                    ColorAnimation {
                                                        duration: 110
                                                        easing.type: Easing.OutCubic
                                                    }
                                                }

                                                // M3 subtle press state layer
                                                Rectangle {
                                                    anchors.fill: parent
                                                    radius: tile.radius
                                                    color: tile.isDanger ? Theme.error : Theme.on_surface
                                                    opacity: tileMouse.pressed ? Theme.statePressed : 0

                                                    Behavior on opacity {
                                                        NumberAnimation {
                                                            duration: Theme.animFast
                                                            easing.type: Easing.OutCubic
                                                        }
                                                    }
                                                }

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 10
                                                    anchors.rightMargin: 12
                                                    spacing: 10

                                                    // Soft pill keycap badge (Pixel M3 tonal contrast)
                                                    Rectangle {
                                                        Layout.preferredHeight: Theme.whichKeyKeycapSize
                                                        Layout.minimumWidth: Theme.whichKeyKeycapSize
                                                        Layout.preferredWidth: Math.max(Theme.whichKeyKeycapSize, keyText.implicitWidth + 14)
                                                        radius: Theme.cornerFull
                                                        color: {
                                                            if (tile.isDanger)
                                                                return Theme.errorContainer
                                                            if (tile.isSubmenu)
                                                                return Theme.primaryContainer
                                                            if (tile.isActivated)
                                                                return Theme.primary
                                                            return Theme.surfaceContainerHighest
                                                        }

                                                        Text {
                                                            id: keyText
                                                            anchors.centerIn: parent
                                                            text: WhichKey.displayKeyLabel(modelData.key)
                                                            color: {
                                                                if (tile.isDanger)
                                                                    return Theme.on_error_container
                                                                if (tile.isSubmenu)
                                                                    return Theme.on_primary_container
                                                                if (tile.isActivated)
                                                                    return Theme.on_primary
                                                                return Theme.on_surface
                                                            }
                                                            font.family: Theme.fontFamily
                                                            font.pixelSize: 13
                                                            font.weight: Font.DemiBold
                                                        }
                                                    }

                                                    // Optional Material Symbols icon
                                                    Text {
                                                        visible: tile.iconName.length > 0
                                                        text: tile.iconName
                                                        color: tile.isDanger ? Theme.error : (tile.isSubmenu ? Theme.primary : Theme.on_surface_variant)
                                                        font.family: Theme.iconFontFamily
                                                        font.pixelSize: Theme.whichKeyIconSize
                                                    }

                                                    // Description label
                                                    Text {
                                                        Layout.fillWidth: true
                                                        text: modelData.desc || modelData.title || modelData.cmd || ""
                                                        color: tile.isDanger ? Theme.error : Theme.on_surface
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: Theme.fontSizeLabelMedium
                                                        font.weight: Font.Medium
                                                        elide: Text.ElideRight
                                                    }

                                                    // Repeat cue for keepOpen items
                                                    Text {
                                                        visible: !tile.isSubmenu && tile.isKeepOpen
                                                        text: "repeat"
                                                        color: Theme.outline
                                                        font.family: Theme.iconFontFamily
                                                        font.pixelSize: 16
                                                    }

                                                    // Trailing chevron for submenus
                                                    Text {
                                                        visible: tile.isSubmenu
                                                        text: "chevron_right"
                                                        color: tile.isDanger ? Theme.error : Theme.on_surface_variant
                                                        font.family: Theme.iconFontFamily
                                                        font.pixelSize: 19
                                                    }
                                                }

                                                MouseArea {
                                                    id: tileMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: WhichKey.triggerItem(tile.modelData)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
