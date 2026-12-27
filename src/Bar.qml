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

            implicitHeight: Theme.barHeight + Theme.barCornerRadius
            exclusiveZone: Theme.barHeight
            color: "transparent"

            // Only the bar surface itself accepts pointer input; corners are click-through
            mask: Region {
                item: barSurface
            }

            // Full-width solid Material Design 3 bar surface
            Rectangle {
                id: barSurface
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: Theme.barHeight
                color: Theme.surfaceContainer

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.animColor
                        easing.type: Easing.OutCubic
                    }
                }

                // --- Left: Workspaces + Dot + Active Window ---
                RowLayout {
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12

                    Components.Workspaces {
                        screen: window.screen
                    }

                    Rectangle {
                        visible: activeWin.visible
                        width: 4
                        height: 4
                        radius: Theme.cornerFull
                        color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55)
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

                // --- Right: Media + Tray + M3 Connected Status Group (Volume · Network · Notifications) ---
                RowLayout {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Components.Media {}
                    Components.Tray {}

                    RowLayout {
                        spacing: 3
                        Layout.alignment: Qt.AlignVCenter

                        Components.Volume {
                            leftRadius: Theme.chipHeight / 2
                            rightRadius: Theme.cornerSm
                        }

                        Components.Network {
                            leftRadius: expanded ? Theme.chipHeight / 2 : Theme.cornerSm
                            rightRadius: expanded ? Theme.chipHeight / 2 : Theme.cornerSm
                        }

                        Components.NotificationButton {
                            leftRadius: Notifications.panelOpen ? Theme.chipHeight / 2 : Theme.cornerSm
                            rightRadius: Theme.chipHeight / 2
                        }
                    }
                }
            }

            // Outward (concave) rounded screen corners directly under the bar
            Components.BarCorner {
                anchors.top: barSurface.bottom
                anchors.topMargin: -1
                anchors.left: barSurface.left
                radius: Theme.barCornerRadius
                fillColor: barSurface.color
                borderColor: Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, Theme.borderAlpha)
            }

            Components.BarCorner {
                anchors.top: barSurface.bottom
                anchors.topMargin: -1
                anchors.right: barSurface.right
                radius: Theme.barCornerRadius
                mirrorX: true
                fillColor: barSurface.color
                borderColor: Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, Theme.borderAlpha)
            }
        }
    }
}
