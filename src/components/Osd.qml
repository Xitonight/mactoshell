import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

// Floating lower-center Material Design 3 OSD pill (volume, brightness, custom)
Scope {
    Variants {
        model: Quickshell.screens

        // qmllint disable uncreatable-type
        PanelWindow {
            id: osdWindow
            required property var modelData
            screen: modelData

            readonly property int surfacePad: 12
            readonly property int slideOffset: 10

            // Keep surface alive while fading out so exit animation completes smoothly
            visible: Osd.shown || pill.opacity > 0.01
            color: "transparent"

            anchors {
                bottom: true
            }

            margins {
                bottom: Theme.osdBottomMargin - surfacePad
            }

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-osd"
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            // Completely click-through so lower-center interactions are never blocked
            mask: Region {}

            implicitWidth: Theme.osdWidth + surfacePad * 2
            implicitHeight: Theme.osdHeight + surfacePad * 2 + slideOffset

            TextMetrics {
                id: labelMetrics
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeLabelMedium
                font.weight: Font.Medium
                text: "100%"
            }

            Rectangle {
                id: pill
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: osdWindow.surfacePad
                width: Theme.osdWidth
                height: Theme.osdHeight
                radius: Theme.osdHeight / 2

                color: Osd.muted ? Theme.errorContainer : Theme.surfaceContainerHigh
                border.width: 1
                border.color: Osd.muted
                    ? Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.40)
                    : Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, Theme.borderAlpha)

                opacity: Osd.shown ? 1 : 0
                transform: Translate {
                    y: Osd.shown ? 0 : osdWindow.slideOffset
                    Behavior on y {
                        NumberAnimation {
                            duration: Theme.animFast
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.animFast
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on color {
                    ColorAnimation {
                        duration: Theme.animFast
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on border.color {
                    ColorAnimation {
                        duration: Theme.animFast
                        easing.type: Easing.OutCubic
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    spacing: 12

                    Text {
                        text: Osd.icon
                        color: Osd.muted ? Theme.on_error_container : Theme.primary
                        font.family: Theme.iconFontFamily
                        font.pixelSize: Theme.iconSize + 1
                        Layout.alignment: Qt.AlignVCenter

                        Behavior on color {
                            ColorAnimation { duration: Theme.animFast }
                        }
                    }

                    // M3 progress track
                    Rectangle {
                        id: track
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        height: Theme.osdTrackHeight
                        radius: Theme.cornerFull
                        color: Osd.muted
                            ? Qt.rgba(Theme.on_error_container.r, Theme.on_error_container.g, Theme.on_error_container.b, 0.20)
                            : Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, 0.40)

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: parent.width * Osd.progress
                            radius: Theme.cornerFull
                            color: Osd.muted ? Theme.error : Theme.primary

                            Behavior on width {
                                NumberAnimation {
                                    duration: Theme.animFast
                                    easing.type: Easing.OutCubic
                                }
                            }
                            Behavior on color {
                                ColorAnimation { duration: Theme.animFast }
                            }
                        }
                    }

                    Text {
                        Layout.preferredWidth: Math.ceil(labelMetrics.advanceWidth) + 4
                        Layout.alignment: Qt.AlignVCenter
                        horizontalAlignment: Text.AlignRight
                        text: Osd.label
                        color: Osd.muted ? Theme.on_error_container : Theme.on_surface
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLabelMedium
                        font.weight: Font.Medium
                        font.features: ({ "tnum": 1 })
                        elide: Text.ElideRight

                        Behavior on color {
                            ColorAnimation { duration: Theme.animFast }
                        }
                    }
                }
            }
        }
    }
}
