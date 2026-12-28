import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."

// Hosts both the real Wayland session lock (WlSessionLock) and the safe non-locking preview window.
Scope {
    // --- Real Wayland Session Lock ---
    WlSessionLock {
        id: sessionLock
        locked: Lockscreen.locked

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

    // --- Non-locking Development Preview (never grabs WlSessionLock) ---
    Variants {
        model: Lockscreen.previewMode ? Quickshell.screens : []

        // qmllint disable uncreatable-type
        PanelWindow {
            id: previewWindow
            required property var modelData
            screen: modelData

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            color: Theme.surfaceContainerLowest

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-lockscreen-preview"
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            LockscreenSurface {
                anchors.fill: parent
                isPrimaryScreen: Lockscreen.isScreenPrimary(previewWindow.screen)
                isPreview: true
            }
        }
    }
}
