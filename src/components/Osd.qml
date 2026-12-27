import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."

// Floating lower-center Material Design 3 Expressive Large Slider OSD
Scope {
    Variants {
        model: Quickshell.screens

        // qmllint disable uncreatable-type
        PanelWindow {
            id: osdWindow
            required property var modelData
            screen: modelData

            readonly property int surfacePad: 24
            readonly property int slideOffset: 14
            readonly property int sliderTotalHeight: Theme.osdIndicatorHeight + Theme.osdIndicatorGap + Theme.osdHandleHeight

            // Keep surface alive while fading out so exit animation completes smoothly
            visible: Osd.shown || osdRoot.opacity > 0.01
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
            implicitHeight: sliderTotalHeight + surfacePad * 2 + slideOffset

            // Single animated source of truth so gaps remain strictly locked every frame
            property real animatedProgress: Osd.progress
            Behavior on animatedProgress {
                NumberAnimation {
                    duration: Theme.animFast
                    easing.type: Easing.OutCubic
                }
            }

            Item {
                id: osdRoot
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: osdWindow.surfacePad
                width: Theme.osdWidth
                height: osdWindow.sliderTotalHeight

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

                // Slider geometry derived strictly from animatedProgress
                readonly property real sliderW: sliderArea.width
                readonly property real hw: Theme.osdHandleWidth
                readonly property real gap: Theme.osdTrackGap
                readonly property real handleLeft: osdWindow.animatedProgress * (sliderW - hw)
                readonly property real handleRight: handleLeft + hw
                readonly property real handleCenterX: handleLeft + hw / 2
                readonly property real activeWidth: Math.max(0, handleLeft - gap)
                readonly property real inactiveLeft: handleRight + gap
                readonly property real inactiveWidth: Math.max(0, sliderW - inactiveLeft)
                readonly property bool iconInsideActive: activeWidth >= (Theme.osdIconSize + 28)

                // Soft outer shadow helper (layered translucent rects, zero shader deps)
                component SoftShadow: Item {
                    id: shadowRoot
                    property real topLeftR: 0
                    property real topRightR: 0
                    property real bottomLeftR: 0
                    property real bottomRightR: 0

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -6
                        anchors.topMargin: -3
                        anchors.bottomMargin: -9
                        topLeftRadius: Math.min(shadowRoot.topLeftR + 6, width / 2)
                        topRightRadius: Math.min(shadowRoot.topRightR + 6, width / 2)
                        bottomLeftRadius: Math.min(shadowRoot.bottomLeftR + 6, width / 2)
                        bottomRightRadius: Math.min(shadowRoot.bottomRightR + 6, width / 2)
                        color: Qt.rgba(Theme.shadow.r, Theme.shadow.g, Theme.shadow.b, 0.14)
                    }
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -3
                        anchors.topMargin: -1
                        anchors.bottomMargin: -5
                        topLeftRadius: Math.min(shadowRoot.topLeftR + 3, width / 2)
                        topRightRadius: Math.min(shadowRoot.topRightR + 3, width / 2)
                        bottomLeftRadius: Math.min(shadowRoot.bottomLeftR + 3, width / 2)
                        bottomRightRadius: Math.min(shadowRoot.bottomRightR + 3, width / 2)
                        color: Qt.rgba(Theme.shadow.r, Theme.shadow.g, Theme.shadow.b, 0.18)
                    }
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -1
                        anchors.topMargin: 0
                        anchors.bottomMargin: -2
                        topLeftRadius: Math.min(shadowRoot.topLeftR + 1, width / 2)
                        topRightRadius: Math.min(shadowRoot.topRightR + 1, width / 2)
                        bottomLeftRadius: Math.min(shadowRoot.bottomLeftR + 1, width / 2)
                        bottomRightRadius: Math.min(shadowRoot.bottomRightR + 1, width / 2)
                        color: Qt.rgba(Theme.shadow.r, Theme.shadow.g, Theme.shadow.b, 0.20)
                    }
                }

                // Floating M3 value indicator pill above the handle
                Item {
                    id: valueIndicatorWrap
                    height: Theme.osdIndicatorHeight
                    width: Math.max(Theme.osdIndicatorHeight + 10, indicatorText.implicitWidth + 24)
                    y: 0
                    x: Math.max(0, Math.min(osdRoot.width - width, osdRoot.handleCenterX - width / 2))

                    Behavior on width {
                        NumberAnimation {
                            duration: Theme.animFast
                            easing.type: Easing.OutCubic
                        }
                    }

                    SoftShadow {
                        anchors.fill: parent
                        topLeftR: Theme.cornerFull
                        topRightR: Theme.cornerFull
                        bottomLeftR: Theme.cornerFull
                        bottomRightR: Theme.cornerFull
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.cornerFull
                        color: Osd.muted ? Theme.error : Theme.on_surface

                        Behavior on color {
                            ColorAnimation {
                                duration: Theme.animFast
                                easing.type: Easing.OutCubic
                            }
                        }

                        Text {
                            id: indicatorText
                            anchors.centerIn: parent
                            text: Osd.label
                            color: Osd.muted ? Theme.on_error : Theme.surface
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeLabelLarge
                            font.weight: Font.Medium
                            font.features: ({ "tnum": 1 })

                            Behavior on color {
                                ColorAnimation { duration: Theme.animFast }
                            }
                        }
                    }
                }

                // M3 Expressive Large Slider body
                Item {
                    id: sliderArea
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: Theme.osdHandleHeight

                    // Shadows layer (drawn behind all track segments & handle)
                    SoftShadow {
                        x: activeTrack.x
                        y: activeTrack.y
                        width: activeTrack.width
                        height: activeTrack.height
                        visible: activeTrack.visible
                        topLeftR: activeTrack.topLeftRadius
                        bottomLeftR: activeTrack.bottomLeftRadius
                        topRightR: activeTrack.topRightRadius
                        bottomRightR: activeTrack.bottomRightRadius
                    }

                    SoftShadow {
                        x: handle.x
                        y: handle.y
                        width: handle.width
                        height: handle.height
                        topLeftR: Theme.cornerFull
                        topRightR: Theme.cornerFull
                        bottomLeftR: Theme.cornerFull
                        bottomRightR: Theme.cornerFull
                    }

                    SoftShadow {
                        x: inactiveTrack.x
                        y: inactiveTrack.y
                        width: inactiveTrack.width
                        height: inactiveTrack.height
                        visible: inactiveTrack.visible
                        topLeftR: inactiveTrack.topLeftRadius
                        bottomLeftR: inactiveTrack.bottomLeftRadius
                        topRightR: inactiveTrack.topRightRadius
                        bottomRightR: inactiveTrack.bottomRightRadius
                    }

                    // Active track (left segment)
                    Rectangle {
                        id: activeTrack
                        x: 0
                        width: osdRoot.activeWidth
                        height: Theme.osdTrackHeight
                        anchors.verticalCenter: parent.verticalCenter
                        visible: osdRoot.activeWidth > 0.5

                        topLeftRadius: Math.min(Theme.osdTrackOuterRadius, width / 2)
                        bottomLeftRadius: Math.min(Theme.osdTrackOuterRadius, width / 2)
                        topRightRadius: Math.min(Theme.osdTrackInnerRadius, width / 2)
                        bottomRightRadius: Math.min(Theme.osdTrackInnerRadius, width / 2)

                        color: Osd.muted ? Theme.error : Theme.primary

                        Behavior on color {
                            ColorAnimation {
                                duration: Theme.animFast
                                easing.type: Easing.OutCubic
                            }
                        }
                    }

                    // Tall vertical pill handle
                    Rectangle {
                        id: handle
                        x: osdRoot.handleLeft
                        width: Theme.osdHandleWidth
                        height: Theme.osdHandleHeight
                        anchors.verticalCenter: parent.verticalCenter
                        radius: Theme.cornerFull

                        color: Osd.muted ? Theme.error : Theme.primary

                        Behavior on color {
                            ColorAnimation {
                                duration: Theme.animFast
                                easing.type: Easing.OutCubic
                            }
                        }
                    }

                    // Inactive track (right segment) — stronger secondaryContainer fill + subtle border
                    Rectangle {
                        id: inactiveTrack
                        x: osdRoot.inactiveLeft
                        width: osdRoot.inactiveWidth
                        height: Theme.osdTrackHeight
                        anchors.verticalCenter: parent.verticalCenter
                        visible: osdRoot.inactiveWidth > 0.5

                        topLeftRadius: Math.min(Theme.osdTrackInnerRadius, width / 2)
                        bottomLeftRadius: Math.min(Theme.osdTrackInnerRadius, width / 2)
                        topRightRadius: Math.min(Theme.osdTrackOuterRadius, width / 2)
                        bottomRightRadius: Math.min(Theme.osdTrackOuterRadius, width / 2)

                        color: Osd.muted ? Theme.errorContainer : Theme.secondaryContainer
                        border.width: 1
                        border.color: Osd.muted
                            ? Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.45)
                            : Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, 0.55)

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

                        // Trailing M3 stop indicator dot
                        Rectangle {
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: Theme.osdStopIndicatorSize
                            height: Theme.osdStopIndicatorSize
                            radius: Theme.cornerFull
                            color: Osd.muted ? Theme.on_error_container : Theme.on_secondary_container
                            opacity: osdRoot.inactiveWidth > 26 ? 1 : 0

                            Behavior on opacity {
                                NumberAnimation { duration: Theme.animFast }
                            }
                            Behavior on color {
                                ColorAnimation { duration: Theme.animFast }
                            }
                        }
                    }

                    // M3 inset icon (sits in active track, or shifts onto inactive track near 0%)
                    Text {
                        id: insetIcon
                        text: Osd.icon
                        font.family: Theme.iconFontFamily
                        font.pixelSize: Theme.osdIconSize
                        anchors.verticalCenter: parent.verticalCenter
                        x: osdRoot.iconInsideActive ? 16 : (osdRoot.inactiveLeft + 16)
                        color: osdRoot.iconInsideActive
                            ? (Osd.muted ? Theme.on_error : Theme.on_primary)
                            : (Osd.muted ? Theme.on_error_container : Theme.on_secondary_container)

                        Behavior on color {
                            ColorAnimation {
                                duration: Theme.animFast
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }
            }
        }
    }
}
