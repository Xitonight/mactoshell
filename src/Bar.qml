import Quickshell
import QtQuick
import QtQuick.Layouts
import "./components" as Components

Scope {
    Variants {
        model: Quickshell.screens

        // qmllint disable uncreatable-type
        PanelWindow {
            id: window
            required property var modelData
            screen: modelData

            anchors {
                top: true
                left: true
                right: true
            }

            implicitHeight: Theme.barHeight
            color: "transparent"

            // Full-width solid Material Design 3 bar surface
            Rectangle {
                anchors.fill: parent
                color: Theme.surfaceContainer

                Behavior on color {
                    ColorAnimation { duration: Theme.animColor; easing.type: Easing.OutCubic }
                }

                // Subtle 1px bottom hairline divider
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 1
                    color: Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, Theme.borderAlpha)
                }

                // --- Left: Workspaces + Divider + Active Window ---
                RowLayout {
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12

                    Components.Workspaces {
                        screen: window.screen
                    }

                    Rectangle {
                        visible: activeWin.visible
                        width: 1
                        height: 20
                        color: Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, 0.7)
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Components.ActiveWindow {
                        id: activeWin
                    }
                }

                // --- Center: Clock & Date ---
                Components.Clock {
                    anchors.centerIn: parent
                }

                // --- Right: Media + Tray + Volume + Network + Notifications ---
                RowLayout {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Components.Media {}
                    Components.Tray {}
                    Components.Volume {}
                    Components.Network {}
                    Components.NotificationButton {}
                }
            }
        }
    }
}
