import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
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
            WlrLayershell.keyboardFocus: Notifications.replyFocusedId !== -1
                ? WlrKeyboardFocus.OnDemand
                : WlrKeyboardFocus.None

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

                        readonly property var notif: modelData ? modelData.notification : null
                        readonly property double slotUpdatedAt: modelData ? modelData.updatedAt : 0

                        property bool dismissing: false
                        property bool dismissHard: false

                        readonly property bool isCritical: notif !== null && notif.urgency === NotificationUrgency.Critical
                        readonly property int timeoutMs: {
                            if (!notif || isCritical)
                                return 0;
                            if (notif.expireTimeout > 0) {
                                // Handle both milliseconds (freedesktop spec) and seconds
                                const ms = notif.expireTimeout < 100
                                    ? notif.expireTimeout * 1000
                                    : notif.expireTimeout;
                                return Math.min(Math.round(ms), 30000);
                            }
                            if (notif.urgency === NotificationUrgency.Low)
                                return Theme.notifLowTimeout;
                            return Theme.notifDefaultTimeout;
                        }

                        Layout.fillWidth: true
                        implicitHeight: card.implicitHeight
                        opacity: 0

                        // Cache the card as a single GPU texture while animating so nested
                        // children blend smoothly with the Wayland alpha buffer (no mid-fade stutter).
                        layer.enabled: enterAnim.running || exitAnim.running
                        layer.smooth: true

                        // Reset expiry timer smoothly when a coalesced notification updates in place
                        onSlotUpdatedAtChanged: {
                            if (!toastSlot.dismissing && toastSlot.timeoutMs > 0 && !card.isHovered && !card.isReplying) {
                                expireTimer.restart();
                            }
                        }

                        function startDismiss(hard) {
                            if (toastSlot.dismissing)
                                return;
                            toastSlot.dismissHard = hard;
                            toastSlot.dismissing = true;
                            exitAnim.start();
                        }

                        Component.onCompleted: enterAnim.start()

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
                                    const n = toastSlot.notif;
                                    const hard = toastSlot.dismissHard;
                                    if (!n)
                                        return;
                                    Qt.callLater(() => {
                                        if (hard)
                                            Notifications.dismissNotification(n);
                                        else
                                            Notifications.dismissPopup(n);
                                    });
                                }
                            }
                        }

                        Timer {
                            id: expireTimer
                            interval: Math.max(100, toastSlot.timeoutMs)
                            repeat: false
                            running: toastSlot.timeoutMs > 0
                                && !toastSlot.dismissing
                                && !card.isHovered
                                && !card.isReplying
                            onTriggered: toastSlot.startDismiss(false)
                        }

                        NotificationCard {
                            id: card
                            anchors.left: parent.left
                            anchors.right: parent.right
                            notification: toastSlot.notif
                            isPopup: true
                            transform: Translate { id: slideTransform }
                            onRequestDismiss: toastSlot.startDismiss(true)
                        }
                    }
                }
            }
        }
    }
}
