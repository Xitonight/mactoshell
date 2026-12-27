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
                    ColorAnimation { duration: Theme.animColor; easing.type: Easing.OutCubic }
                }

                // Delicate 1px inner top highlight sheen for subtle depth
                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 1
                    color: Qt.rgba(Theme.on_surface.r, Theme.on_surface.g, Theme.on_surface.b, 0.04)
                }

                // Subtle 1px bottom hairline divider (inset to join the outward corner arcs)
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: Theme.barCornerRadius
                    anchors.rightMargin: Theme.barCornerRadius
                    anchors.bottom: parent.bottom
                    height: 1
                    color: Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, Theme.borderAlpha)
                }

                // --- Left: Workspaces + Divider + Active Window ---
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
                        width: 2
                        height: 16
                        radius: Theme.cornerFull
                        color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.45)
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
