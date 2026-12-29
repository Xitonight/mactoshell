import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."

// Hosts the real Wayland session lock (WlSessionLock), the pre-lock glass transition overlay,
// and the safe non-locking preview window.
Scope {
    // --- Real Wayland Session Lock ---
    WlSessionLock {
        id: sessionLock
        locked: Lockscreen.locked

        // Only tear down the pre-lock transition overlay once the compositor confirms
        // the real lockscreen surface is displayed on screen (zero-flash atomic handoff).
        onSecureChanged: {
            if (secure && Lockscreen.preLocking)
                Lockscreen.releasePreLock()
        }

        // qmllint disable uncreatable-type
        WlSessionLockSurface {
            id: lockSurface
            color: Theme.surfaceContainerLowest

            LockscreenSurface {
                anchors.fill: parent
                isPrimaryScreen: Lockscreen.isScreenPrimary(lockSurface.screen)
                isPreview: false
            }
        }
    }

    // --- Pre-Lock Glass Transition Overlay (real lock only, covers live desktop before WlSessionLock) ---
    Variants {
        model: Lockscreen.preLocking ? Quickshell.screens : []

        // qmllint disable uncreatable-type
        PanelWindow {
            id: preLockWindow
            required property var modelData
            screen: modelData

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            color: "transparent"

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-lockscreen-prelock"
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            LockscreenTransitionOverlay {
                anchors.fill: parent
                targetScreen: preLockWindow.screen
                active: Lockscreen.preLocking
                onFinished: {
                    if (Lockscreen.isScreenPrimary(preLockWindow.screen))
                        Lockscreen.finishPreLock()
                }
            }
        }
    }

    // --- Non-locking Development Preview (never grabs WlSessionLock) ---
    Variants {
        model: Lockscreen.previewMode ? Quickshell.screens : []

        // qmllint disable uncreatable-type
        PanelWindow {
            id: previewWindow
            required property var modelData
            screen: modelData

            property bool introRunning: false
            readonly property int replaySeq: Lockscreen.transitionReplaySeq

            function triggerIntro() {
                previewWindow.introRunning = true
                previewIntroOverlay.start()
            }

            Component.onCompleted: previewWindow.triggerIntro()
            onReplaySeqChanged: previewWindow.triggerIntro()

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            // Transparent while the glass intro plays so the live desktop is visible underneath
            color: previewWindow.introRunning ? "transparent" : Theme.surfaceContainerLowest

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-lockscreen-preview"
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            LockscreenSurface {
                anchors.fill: parent
                isPrimaryScreen: Lockscreen.isScreenPrimary(previewWindow.screen)
                isPreview: true
                visible: !previewWindow.introRunning
                opacity: previewWindow.introRunning ? 0 : 1
            }

            LockscreenTransitionOverlay {
                id: previewIntroOverlay
                anchors.fill: parent
                targetScreen: previewWindow.screen
                active: false
                visible: previewWindow.introRunning
                onFinished: previewWindow.introRunning = false
            }
        }
    }
}
