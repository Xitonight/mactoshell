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
            implicitHeight: Math.min(panelCol.implicitHeight + 36, Theme.notifCenterMaxHeight)

            Rectangle {
                id: container
                anchors.fill: parent
                radius: Theme.cornerXl
                color: Theme.surfaceContainerLow
                border.width: 1
                border.color: Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, Theme.borderAlpha)
                focus: true

                Keys.onEscapePressed: Notifications.closePanel()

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

                            RowLayout {
                                id: dndRow
                                anchors.centerIn: parent
                                spacing: 6

                                Text {
                                    text: Notifications.dnd ? "notifications_off" : "notifications"
                                    color: Notifications.dnd ? Theme.on_secondary_container : Theme.on_surface_variant
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: 16
                                }

                                Text {
                                    text: "DND"
                                    color: Notifications.dnd ? Theme.on_secondary_container : Theme.on_surface_variant
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.notifFontSizeMeta
                                    font.weight: Font.Medium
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
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 24
                        Layout.bottomMargin: 28
                        spacing: 8
                        visible: Notifications.history.length === 0

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: Notifications.dnd ? "notifications_off" : "notifications"
                            color: Theme.outline
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 36
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: Notifications.dnd ? "Do Not Disturb is on" : "All caught up"
                            color: Theme.on_surface_variant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.notifFontSizeBody
                            font.weight: Font.Medium
                        }
                    }

                    // --- Scrollable Notification List ---
                    ListView {
                        id: listView
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(contentHeight, Theme.notifCenterMaxHeight - 104)
                        visible: Notifications.history.length > 0
                        clip: true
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
