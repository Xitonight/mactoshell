pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Pam
import Quickshell.Services.UPower

Singleton {
    id: root

    // --- Lock & Preview State ---
    property bool locked: false
    property bool previewMode: false
    property bool preLocking: false
    readonly property bool active: locked || previewMode
    property int transitionReplaySeq: 0

    // "idle" (Stage 1: clock + date) | "input" (Stage 2: password pill revealed)
    property string stage: "idle"

    // "idle" | "verifying" | "error" | "unlocked"
    property string authState: "idle"
    property string errorMessage: ""
    property int errorCount: 0
    property int submitPulse: 0

    // Active monitor name captured when locking/previewing (input pill only shows here)
    property string activeScreenName: ""

    // --- Live Visual Variant Toggles (for side-by-side comparison) ---
    property bool lockIconContained: false
    property bool shiftClockOnInput: true
    property bool accentClock: true

    // Internal pending password buffer cleared immediately after PAM consumes it
    property string _pendingPassword: ""
    property bool _simulatingAuth: false

    // Signal used to clear TextInput fields on surfaces cleanly
    signal clearPasswordRequested

    // --- Battery Readout (UPower, zero polling, auto-hides on desktops) ---
    readonly property var batteryDevice: UPower.displayDevice
    readonly property bool hasBattery: batteryDevice !== null && batteryDevice.ready && batteryDevice.isLaptopBattery
    readonly property int batteryPercent: hasBattery ? Math.max(0, Math.min(100, Math.round(batteryDevice.percentage * 100))) : 0
    readonly property bool batteryCharging: hasBattery && (batteryDevice.state === UPowerDeviceState.Charging || batteryDevice.state === UPowerDeviceState.FullyCharged || batteryDevice.state === UPowerDeviceState.PendingCharge)
    readonly property string batteryIcon: {
        if (!hasBattery)
            return "battery_unknown"
        if (batteryCharging)
            return "battery_charging_full"
        if (batteryPercent >= 90)
            return "battery_full"
        if (batteryPercent >= 70)
            return "battery_6_bar"
        if (batteryPercent >= 55)
            return "battery_5_bar"
        if (batteryPercent >= 40)
            return "battery_4_bar"
        if (batteryPercent >= 25)
            return "battery_3_bar"
        if (batteryPercent >= 12)
            return "battery_2_bar"
        if (batteryPercent >= 5)
            return "battery_1_bar"
        return "battery_0_bar"
    }

    function captureActiveScreen() {
        const focused = Hyprland.focusedMonitor
        if (focused && focused.name && focused.name.length > 0) {
            root.activeScreenName = focused.name
            return
        }
        if (Quickshell.screens && Quickshell.screens.length > 0)
            root.activeScreenName = Quickshell.screens[0].name
        else
            root.activeScreenName = ""
    }

    function replayTransition() {
        if (!root.active)
            return
        root.resetTransientState()
        root.transitionReplaySeq += 1
    }

    function finishPreLock() {
        if (!root.preLocking)
            return
        preLockFinishTimer.stop()
        // Keep preLockWindow alive until WlSessionLock.secure confirms the compositor
        // has displayed the first lockscreen frame (eliminates the 1-frame swap flash).
        root.locked = true
        preLockReleaseTimer.restart()
    }

    function releasePreLock() {
        preLockReleaseTimer.stop()
        if (root.preLocking)
            root.preLocking = false
    }

    function resetTransientState() {
        root.stage = "idle"
        root.authState = "idle"
        root.errorMessage = ""
        root._pendingPassword = ""
        root._simulatingAuth = false
        inactivityTimer.stop()
        errorResetTimer.stop()
        unlockFinishTimer.stop()
        simVerifyTimer.stop()
        root.clearPasswordRequested()
    }

    function lock() {
        if (root.locked || root.preLocking)
            return
        root.previewMode = false
        root.captureActiveScreen()
        root.resetTransientState()
        root.preLocking = true
        preLockFinishTimer.interval = Theme.lockPreLockDuration + 120
        preLockFinishTimer.restart()
    }

    function unlock() {
        preLockFinishTimer.stop()
        preLockReleaseTimer.stop()
        root.preLocking = false
        root.locked = false
        root.previewMode = false
        root.resetTransientState()
    }

    function preview() {
        if (root.locked || root.preLocking)
            return
        root.captureActiveScreen()
        root.resetTransientState()
        root.previewMode = true
        root.transitionReplaySeq += 1
    }

    function hidePreview() {
        if (!root.previewMode)
            return
        root.previewMode = false
        root.resetTransientState()
    }

    function enterInputStage() {
        if (!root.active || root.authState === "unlocked")
            return
        root.stage = "input"
        root.bumpInactivity()
    }

    function returnToIdleStage() {
        if (root.authState === "verifying" || root.authState === "unlocked")
            return
        root.stage = "idle"
        root.authState = "idle"
        root.errorMessage = ""
        root._pendingPassword = ""
        inactivityTimer.stop()
        errorResetTimer.stop()
        root.clearPasswordRequested()
    }

    function bumpInactivity() {
        if (!root.active || root.stage !== "input")
            return
        if (root.authState === "verifying" || root.authState === "unlocked") {
            inactivityTimer.stop()
            return
        }
        inactivityTimer.restart()
    }

    function triggerError(message) {
        root.authState = "error"
        root.errorMessage = message || "Try again"
        root.errorCount += 1
        root._pendingPassword = ""
        root._simulatingAuth = false
        root.clearPasswordRequested()
        errorResetTimer.restart()
        root.bumpInactivity()
    }

    function triggerUnlockSuccess() {
        root.authState = "unlocked"
        root.errorMessage = ""
        root._pendingPassword = ""
        root._simulatingAuth = false
        inactivityTimer.stop()
        errorResetTimer.stop()
        unlockFinishTimer.restart()
    }

    function submit(password) {
        if (!root.active || root.authState === "verifying" || root.authState === "unlocked")
            return
        if (!password || password.length === 0) {
            root.triggerError("Enter password")
            return
        }

        root.submitPulse += 1
        root.errorMessage = ""
        root.authState = "verifying"
        inactivityTimer.stop()

        // In non-locking preview mode, simulate verification safely unless user tests real lock
        if (root.previewMode && !root.locked) {
            root._simulatingAuth = true
            simVerifyTimer.interval = 1200
            simVerifyTimer.restart()
            return
        }

        root._pendingPassword = password
        if (pam.active)
            pam.abort()
        pam.start()
    }

    function isScreenPrimary(screen) {
        if (!screen)
            return false
        if (root.activeScreenName.length === 0)
            return Quickshell.screens.length > 0 && Quickshell.screens[0].name === screen.name
        return screen.name === root.activeScreenName
    }

    PamContext {
        id: pam
        config: "login"
        user: Quickshell.env("USER")

        onPamMessage: {
            if (responseRequired) {
                const pw = root._pendingPassword
                root._pendingPassword = ""
                respond(pw)
            }
        }

        onCompleted: result => {
            root._pendingPassword = ""
            if (result === PamResult.Success) {
                root.triggerUnlockSuccess()
            } else {
                root.triggerError("Try again")
            }
        }
    }

    Timer {
        id: inactivityTimer
        interval: Theme.lockInactivityTimeout
        repeat: false
        onTriggered: root.returnToIdleStage()
    }

    Timer {
        id: errorResetTimer
        interval: 1800
        repeat: false
        onTriggered: {
            if (root.authState === "error") {
                root.authState = "idle"
                root.errorMessage = ""
            }
        }
    }

    Timer {
        id: unlockFinishTimer
        interval: 650
        repeat: false
        onTriggered: root.unlock()
    }

    Timer {
        id: preLockFinishTimer
        interval: Theme.lockPreLockDuration + 120
        repeat: false
        onTriggered: root.finishPreLock()
    }

    // Safety fallback in case a compositor never signals WlSessionLock.secure
    Timer {
        id: preLockReleaseTimer
        interval: 180
        repeat: false
        onTriggered: root.releasePreLock()
    }

    Timer {
        id: simVerifyTimer
        interval: 1500
        repeat: false
        onTriggered: {
            if (root._simulatingAuth)
                root.triggerUnlockSuccess()
        }
    }

    IpcHandler {
        target: "lockscreen"

        function lock(): void {
            root.lock()
        }

        function unlock(): void {
            root.unlock()
        }

        function preview(): void {
            root.preview()
        }

        function hidePreview(): void {
            root.hidePreview()
        }

        function setStage(stageName: string): void {
            if (!root.active)
                root.preview()
            if (stageName === "input")
                root.enterInputStage()
            else
                root.returnToIdleStage()
        }

        function toggleLockContainer(): bool {
            root.lockIconContained = !root.lockIconContained
            return root.lockIconContained
        }

        function toggleClockShift(): bool {
            root.shiftClockOnInput = !root.shiftClockOnInput
            return root.shiftClockOnInput
        }

        function toggleClockAccent(): bool {
            root.accentClock = !root.accentClock
            return root.accentClock
        }

        function simulateVerify(ms: int): void {
            if (!root.previewMode)
                root.preview()
            root.stage = "input"
            root.authState = "verifying"
            root._simulatingAuth = true
            inactivityTimer.stop()
            simVerifyTimer.interval = Math.max(300, ms || 1600)
            simVerifyTimer.restart()
        }

        function simulateError(): void {
            if (!root.previewMode)
                root.preview()
            root.stage = "input"
            root.triggerError("Try again")
        }

        function simulateUnlock(): void {
            if (!root.previewMode)
                root.preview()
            root.triggerUnlockSuccess()
        }

        function replayTransition(): void {
            if (!root.previewMode && !root.locked)
                root.preview()
            else
                root.replayTransition()
        }
    }
}
