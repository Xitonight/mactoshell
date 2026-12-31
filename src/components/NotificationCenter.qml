import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

// Material Design 3 top-center Notification Center drawer
Scope {
    Variants {
        model: Quickshell.screens

        // qmllint disable uncreatable-type
        PanelWindow {
            id: centerWindow
            required property var modelData
            screen: modelData

            visible: Notifications.panelOpen
            color: "transparent"

            anchors {
                top: true
            }

            margins {
                top: Theme.barHeight + 10
            }

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-notification-center"
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: Notifications.panelOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

            implicitWidth: Theme.notifCenterWidth
            implicitHeight: Theme.notifCenterMaxHeight

            // Only the visible card accepts pointer input; empty space below is click-through
            mask: Region {
                item: container
            }

            onVisibleChanged: {
                if (visible) {
                    scrollAnim.stop()
                    listView.contentY = 0
                    Qt.callLater(() => container.forceActiveFocus())
                }
            }

            readonly property int scrollStep: 120
            property real dndIconScale: 1.0
            property real dndIconRotation: 0

            Connections {
                target: Notifications
                function onDndChanged() {
                    if (!centerWindow.visible)
                        return
                    dndMutedAnim.stop()
                    bellRingAnim.stop()
                    if (Notifications.dnd)
                        dndMutedAnim.start()
                    else
                        bellRingAnim.start()
                }
            }

            // Subtle muted dip + tilt when DND turns on
            ParallelAnimation {
                id: dndMutedAnim
                SequentialAnimation {
                    NumberAnimation {
                        target: centerWindow
                        property: "dndIconScale"
                        to: 0.94
                        duration: 60
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: centerWindow
                        property: "dndIconScale"
                        to: 1.0
                        duration: 130
                        easing.type: Easing.OutCubic
                    }
                }
                SequentialAnimation {
                    NumberAnimation {
                        target: centerWindow
                        property: "dndIconRotation"
                        to: -4
                        duration: 60
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: centerWindow
                        property: "dndIconRotation"
                        to: 0
                        duration: 130
                        easing.type: Easing.OutCubic
                    }
                }
            }

            // Subtle bell sway + scale pop when DND turns off
            ParallelAnimation {
                id: bellRingAnim
                SequentialAnimation {
                    NumberAnimation {
                        target: centerWindow
                        property: "dndIconScale"
                        to: 0.94
                        duration: 55
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: centerWindow
                        property: "dndIconScale"
                        to: 1.0
                        duration: 130
                        easing.type: Easing.OutCubic
                    }
                }
                SequentialAnimation {
                    NumberAnimation {
                        target: centerWindow
                        property: "dndIconRotation"
                        to: 5
                        duration: 60
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: centerWindow
                        property: "dndIconRotation"
                        to: -3
                        duration: 75
                        easing.type: Easing.InOutCubic
                    }
                    NumberAnimation {
                        target: centerWindow
                        property: "dndIconRotation"
                        to: 0
                        duration: 85
                        easing.type: Easing.OutCubic
                    }
                }
            }

            function scrollBy(delta) {
                if (Notifications.history.length === 0)
                    return
                const maxY = Math.max(0, listView.contentHeight - listView.height)
                const base = scrollAnim.running ? scrollAnim.to : listView.contentY
                const nextY = Math.max(0, Math.min(maxY, base + delta))
                if (nextY === listView.contentY && !scrollAnim.running)
                    return
                scrollAnim.stop()
                scrollAnim.from = listView.contentY
                scrollAnim.to = nextY
                scrollAnim.start()
            }

            NumberAnimation {
                id: scrollAnim
                target: listView
                property: "contentY"
                duration: Theme.animFast
                easing.type: Easing.OutCubic
            }

            Rectangle {
                id: container
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                readonly property real targetBodyHeight: Notifications.history.length === 0 ? (emptyState.implicitHeight + 52) : Math.min(listView.contentHeight, Theme.notifCenterMaxHeight - 104)
                height: Math.min(headerRow.implicitHeight + 14 + targetBodyHeight + 36, Theme.notifCenterMaxHeight)
                clip: true
                radius: Theme.cornerXl
                color: Theme.surfaceContainerLow
                border.width: 1
                border.color: Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, Theme.borderAlpha)
                focus: true

                Behavior on height {
                    enabled: centerWindow.visible
                    NumberAnimation {
                        duration: Theme.animFast
                        easing.type: Easing.OutCubic
                    }
                }

                Keys.onEscapePressed: Notifications.closePanel()
                Keys.onPressed: event => {
                    if (Notifications.replyFocusedId !== -1)
                        return
                    const ctrl = (event.modifiers & Qt.ControlModifier) !== 0
                    const alt = (event.modifiers & Qt.AltModifier) !== 0
                    const shift = (event.modifiers & Qt.ShiftModifier) !== 0
                    if (alt || shift)
                        return
                    if (ctrl) {
                        if (event.key === Qt.Key_D) {
                            centerWindow.scrollBy(Math.round(listView.height * 0.5))
                            event.accepted = true
                        } else if (event.key === Qt.Key_U) {
                            centerWindow.scrollBy(-Math.round(listView.height * 0.5))
                            event.accepted = true
                        }
                        return
                    }

                    if (event.key === Qt.Key_J) {
                        centerWindow.scrollBy(centerWindow.scrollStep)
                        event.accepted = true
                    } else if (event.key === Qt.Key_K) {
                        centerWindow.scrollBy(-centerWindow.scrollStep)
                        event.accepted = true
                    } else if (event.key === Qt.Key_C) {
                        Notifications.clearAll()
                        event.accepted = true
                    } else if (event.key === Qt.Key_D) {
                        Notifications.toggleDnd()
                        event.accepted = true
                    }
                }

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.animColor
                        easing.type: Easing.OutCubic
                    }
                }

                ColumnLayout {
                    id: panelCol
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 14

                    // --- Header ---
                    RowLayout {
                        id: headerRow
                        Layout.fillWidth: true
                        spacing: 10

                        Text {
                            text: "Notifications"
                            color: Theme.on_surface
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.notifFontSizeTitle
                            font.weight: Font.DemiBold
                        }

                        Rectangle {
                            visible: Notifications.history.length > 0
                            implicitHeight: 24
                            implicitWidth: Math.max(24, countText.implicitWidth + 12)
                            radius: Theme.cornerFull
                            color: Theme.primaryContainer

                            Text {
                                id: countText
                                anchors.centerIn: parent
                                text: Notifications.history.length
                                color: Theme.on_primary_container
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.notifFontSizeMeta
                                font.weight: Font.DemiBold
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        // DND toggle chip
                        Rectangle {
                            implicitHeight: 34
                            implicitWidth: dndRow.implicitWidth + 20
                            radius: Theme.cornerFull
                            color: Notifications.dnd ? Theme.secondaryContainer : Theme.surfaceContainerHigh

                            Behavior on color {
                                ColorAnimation {
                                    duration: Theme.animFast
                                    easing.type: Easing.OutCubic
                                }
                            }

                            RowLayout {
                                id: dndRow
                                anchors.centerIn: parent
                                spacing: 6

                                Text {
                                    text: Notifications.dnd ? "notifications_off" : "notifications"
                                    color: Notifications.dnd ? Theme.on_secondary_container : Theme.on_surface_variant
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: 16
                                    transformOrigin: Item.Top
                                    scale: centerWindow.dndIconScale
                                    rotation: centerWindow.dndIconRotation

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: Theme.animFast
                                            easing.type: Easing.OutCubic
                                        }
                                    }
                                }

                                Text {
                                    text: "DND"
                                    color: Notifications.dnd ? Theme.on_secondary_container : Theme.on_surface_variant
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.notifFontSizeMeta
                                    font.weight: Font.Medium

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: Theme.animFast
                                            easing.type: Easing.OutCubic
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Notifications.toggleDnd()
                            }
                        }

                        // Clear all chip
                        Rectangle {
                            visible: Notifications.history.length > 0
                            implicitHeight: 34
                            implicitWidth: clearLabel.implicitWidth + 20
                            radius: Theme.cornerFull
                            color: Theme.surfaceContainerHigh

                            Text {
                                id: clearLabel
                                anchors.centerIn: parent
                                text: "Clear all"
                                color: Theme.primary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.notifFontSizeMeta
                                font.weight: Font.Medium
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Notifications.clearAll()
                            }
                        }
                    }

                    // --- Empty State ---
                    Item {
                        id: emptyState
                        Layout.fillWidth: true
                        Layout.topMargin: 24
                        Layout.bottomMargin: 28
                        implicitHeight: emptyCol.implicitHeight
                        visible: Notifications.history.length === 0
                        opacity: visible ? 1 : 0

                        Behavior on opacity {
                            enabled: centerWindow.visible
                            NumberAnimation {
                                duration: Theme.animFast
                                easing.type: Easing.OutCubic
                            }
                        }

                        Column {
                            id: emptyCol
                            anchors.centerIn: parent
                            spacing: 8

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                horizontalAlignment: Text.AlignHCenter
                                text: Notifications.dnd ? "notifications_off" : "notifications"
                                color: Theme.outline
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 36
                                transformOrigin: Item.Top
                                scale: centerWindow.dndIconScale
                                rotation: centerWindow.dndIconRotation
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                horizontalAlignment: Text.AlignHCenter
                                text: Notifications.dnd ? "Do Not Disturb is on" : "All caught up"
                                color: Theme.on_surface_variant
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.notifFontSizeBody
                                font.weight: Font.Medium
                            }
                        }
                    }

                    // --- Scrollable Notification List ---
                    ListView {
                        id: listView
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(contentHeight, Theme.notifCenterMaxHeight - 104)
                        visible: Notifications.history.length > 0
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        spacing: 10
                        model: Notifications.history

                        delegate: NotificationCard {
                            required property var modelData
                            width: listView.width
                            notification: modelData
                            isPopup: false
                            onRequestDismiss: Notifications.dismissNotification(modelData)
                        }
                    }
                }
            }
        }
    }
}
