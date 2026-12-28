import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

// Floating top-center toast popup stack directly below the solid bar
Scope {
    Variants {
        model: Quickshell.screens

        // qmllint disable uncreatable-type
        PanelWindow {
            id: popupWindow
            required property var modelData
            screen: modelData

            readonly property var visibleSlots: Notifications.popupSlots.slice(0, Theme.notifMaxPopups)
            readonly property int surfacePad: 12

            visible: visibleSlots.length > 0
            color: "transparent"

            anchors {
                top: true
            }

            margins {
                top: Theme.barHeight + 10 - surfacePad
            }

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-notifications"
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: Notifications.replyFocusedId !== -1 ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

            // Small transparent padding prevents rounded corners/borders from
            // clipping against the Wayland surface edge during resize.
            implicitWidth: Theme.notifWidth + surfacePad * 2
            implicitHeight: Math.max(1, stack.implicitHeight + surfacePad * 2)

            ColumnLayout {
                id: stack
                anchors.top: parent.top
                anchors.topMargin: popupWindow.surfacePad
                anchors.horizontalCenter: parent.horizontalCenter
                width: Theme.notifWidth
                spacing: 10

                Repeater {
                    model: ScriptModel {
                        values: popupWindow.visibleSlots
                        objectProp: "slotKey"
                    }

                    delegate: Item {
                        id: toastSlot
                        required property var modelData

                        readonly property var slot: modelData
                        readonly property var notif: modelData ? modelData.notification : null
                        readonly property bool dismissing: modelData ? modelData.dismissing : false
                        readonly property bool dismissHard: modelData ? modelData.dismissHard : false

                        Layout.fillWidth: true
                        implicitHeight: card.implicitHeight
                        opacity: 0

                        // Cache the card as a single GPU texture while animating so nested
                        // children blend smoothly with the Wayland alpha buffer (no mid-fade stutter).
                        layer.enabled: enterAnim.running || exitAnim.running
                        layer.smooth: true

                        onDismissingChanged: {
                            if (dismissing)
                                exitAnim.start()
                        }

                        Component.onCompleted: {
                            if (toastSlot.dismissing)
                                exitAnim.start()
                            else
                                enterAnim.start()
                        }

                        ParallelAnimation {
                            id: enterAnim
                            NumberAnimation {
                                target: toastSlot
                                property: "opacity"
                                from: 0
                                to: 1
                                duration: Theme.animNormal
                                easing.type: Easing.OutCubic
                            }
                            NumberAnimation {
                                target: slideTransform
                                property: "y"
                                from: -10
                                to: 0
                                duration: Theme.animNormal
                                easing.type: Easing.OutCubic
                            }
                        }

                        SequentialAnimation {
                            id: exitAnim
                            ParallelAnimation {
                                NumberAnimation {
                                    target: toastSlot
                                    property: "opacity"
                                    to: 0
                                    duration: 200
                                    easing.type: Easing.OutCubic
                                }
                                NumberAnimation {
                                    target: slideTransform
                                    property: "y"
                                    to: -10
                                    duration: 200
                                    easing.type: Easing.OutCubic
                                }
                            }
                            ScriptAction {
                                script: {
                                    const n = toastSlot.notif
                                    const hard = toastSlot.dismissHard
                                    if (!n)
                                        return
                                    Qt.callLater(() => {
                                        if (hard)
                                            Notifications.dismissNotification(n)
                                        else
                                            Notifications.dismissPopup(n)
                                    })
                                }
                            }
                        }

                        NotificationCard {
                            id: card
                            anchors.left: parent.left
                            anchors.right: parent.right
                            notification: toastSlot.notif
                            isPopup: true
                            property bool _countedHover: false

                            onIsHoveredChanged: {
                                if (toastSlot.slot && isHovered !== _countedHover) {
                                    _countedHover = isHovered
                                    Notifications.setSlotHovered(toastSlot.slot, isHovered)
                                }
                            }

                            Component.onDestruction: {
                                if (_countedHover && toastSlot.slot)
                                    Notifications.setSlotHovered(toastSlot.slot, false)
                            }

                            transform: Translate {
                                id: slideTransform
                            }
                            onRequestDismiss: Notifications.beginDismissSlot(toastSlot.slot, true)
                        }
                    }
                }
            }
        }
    }
}
