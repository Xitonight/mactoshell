pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Singleton {
    id: root

    // Reactive notification lists (newest first)
    property var history: []
    property var popups: []        // Current Notification objects (used by smartAction)
    property var popupSlots: []    // Persistent QtObject slots for flicker-free popup updates
    property var timestamps: ({})
    property var coalesceKeys: ({})
    property var groupKeys: ({})
    property var groupedMessages: ({})
    property var supersededIds: ({})

    property bool dnd: false
    property bool panelOpen: false
    property int unreadCount: 0

    // Inline reply focus state for smart Super + N keybind
    property int replyFocusedId: -1
    property int replyFocusRequestId: -1

    Component {
        id: popupSlotComponent
        QtObject {
            id: slotObj
            property string slotKey: ""
            property var notification: null
            property double updatedAt: 0
            property bool dismissing: false
            property bool dismissHard: false
            property int hoverCount: 0

            readonly property bool isCritical: notification !== null && notification.urgency === NotificationUrgency.Critical
            readonly property bool isReplying: notification !== null && root.replyFocusedId === notification.id
            readonly property int timeoutMs: {
                if (!notification || isCritical)
                    return 0
                if (notification.expireTimeout > 0) {
                    // Handle both milliseconds (freedesktop spec) and seconds
                    const ms = notification.expireTimeout < 100 ? notification.expireTimeout * 1000 : notification.expireTimeout
                    return Math.min(Math.round(ms), 30000)
                }
                if (notification.urgency === NotificationUrgency.Low)
                    return Theme.notifLowTimeout
                return Theme.notifDefaultTimeout
            }

            function restartTimer() {
                if (!slotObj.dismissing && slotObj.timeoutMs > 0 && slotObj.hoverCount === 0 && !slotObj.isReplying)
                    expireTimer.restart()
            }

            // Single shared expiry timer per popup slot (avoids duplicate timers across monitors)
            property Timer expireTimer: Timer {
                id: expireTimer
                interval: Math.max(100, slotObj.timeoutMs)
                repeat: false
                running: slotObj.timeoutMs > 0 && !slotObj.dismissing && slotObj.hoverCount === 0 && !slotObj.isReplying
                onTriggered: root.beginDismissSlot(slotObj, false)
            }
        }
    }

    function setSlotHovered(slot, hovered) {
        if (!slot)
            return
        if (hovered)
            slot.hoverCount += 1
        else
            slot.hoverCount = Math.max(0, slot.hoverCount - 1)
    }

    function beginDismissSlot(slot, hard) {
        if (!slot || slot.dismissing)
            return
        slot.dismissHard = Boolean(hard)
        slot.dismissing = true
    }

    NotificationServer {
        id: server
        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        actionsSupported: true
        actionIconsSupported: true
        imageSupported: true
        inlineReplySupported: true

        onNotification: notification => {
            root.handleIncoming(notification)
        }
    }

    function syncHintFor(notification) {
        if (!notification || !notification.hints)
            return ""
        const h = notification.hints
        const canonical = h["x-canonical-private-synchronous"]
        if (canonical !== undefined && String(canonical).length > 0)
            return String(canonical)
        const sync = h["synchronous"]
        if (sync !== undefined && String(sync).length > 0)
            return String(sync)
        return ""
    }

    function coalesceKeyFor(notification) {
        const hint = root.syncHintFor(notification)
        if (hint.length > 0)
            return `sync:${hint}`
        return ""
    }

    function groupKeyFor(notification) {
        if (!notification)
            return ""
        const summary = (notification.summary || "").trim()
        if (summary.length === 0)
            return ""
        const app = (notification.appName || "").trim()
        return `group:${app}::${summary}`
    }

    function messagesFor(id) {
        return root.groupedMessages[id] || []
    }

    function findHistoryIndexByGroupKey(key) {
        for (let i = 0; i < root.history.length; i++) {
            const id = root.history[i].id
            if (root.groupKeys[id] === key)
                return i
        }
        return -1
    }

    function cleanupNotificationMeta(id) {
        if (root.groupKeys[id] !== undefined) {
            const nextGroupKeys = Object.assign({}, root.groupKeys)
            delete nextGroupKeys[id]
            root.groupKeys = nextGroupKeys
        }
        if (root.groupedMessages[id] !== undefined) {
            const nextMsgs = Object.assign({}, root.groupedMessages)
            delete nextMsgs[id]
            root.groupedMessages = nextMsgs
        }
        if (root.coalesceKeys[id] !== undefined) {
            const nextKeys = Object.assign({}, root.coalesceKeys)
            delete nextKeys[id]
            root.coalesceKeys = nextKeys
        }
    }

    function markSuperseded(oldNotification) {
        if (!oldNotification)
            return
        const sup = Object.assign({}, root.supersededIds)
        sup[oldNotification.id] = true
        root.supersededIds = sup
        oldNotification.dismiss()
    }

    function findPopupSlotIndexByKey(key) {
        for (let i = 0; i < root.popupSlots.length; i++) {
            if (root.popupSlots[i].slotKey === key)
                return i
        }
        return -1
    }

    function findHistoryIndexByKey(key) {
        for (let i = 0; i < root.history.length; i++) {
            const id = root.history[i].id
            if (root.coalesceKeys[id] === key)
                return i
        }
        return -1
    }

    function handleIncoming(notification) {
        notification.tracked = true

        const now = Date.now()
        const syncKey = root.coalesceKeyFor(notification)
        const hasSyncHint = syncKey.length > 0
        const groupKey = hasSyncHint ? "" : root.groupKeyFor(notification)
        const hasGroupKey = groupKey.length > 0

        if (hasSyncHint) {
            const nextKeys = Object.assign({}, root.coalesceKeys)
            nextKeys[notification.id] = syncKey
            root.coalesceKeys = nextKeys
        } else if (hasGroupKey) {
            const nextGroupKeys = Object.assign({}, root.groupKeys)
            nextGroupKeys[notification.id] = groupKey
            root.groupKeys = nextGroupKeys
        }

        const ts = Object.assign({}, root.timestamps)
        ts[notification.id] = now
        root.timestamps = ts

        // Track Android-style stacked messages for matching app + summary groups
        const historyIdx = (!notification.transient) ? (hasSyncHint ? root.findHistoryIndexByKey(syncKey) : (hasGroupKey ? root.findHistoryIndexByGroupKey(groupKey) : -1)) : -1
        const existingHistory = historyIdx >= 0 ? root.history[historyIdx] : null

        const slotIdx = (!root.dnd && !notification.lastGeneration) ? (hasSyncHint ? root.findPopupSlotIndexByKey(syncKey) : (hasGroupKey ? root.findPopupSlotIndexByKey(groupKey) : -1)) : -1
        const existingSlot = slotIdx >= 0 ? root.popupSlots[slotIdx] : null
        const existingSlotNotif = existingSlot !== null ? existingSlot.notification : null

        const prevGroupNotif = (hasGroupKey && existingHistory !== null && existingHistory.id !== notification.id) ? existingHistory : ((hasGroupKey && existingSlotNotif !== null && existingSlotNotif.id !== notification.id) ? existingSlotNotif : null)

        if (hasGroupKey) {
            const nextMsgs = Object.assign({}, root.groupedMessages)
            let merged = []
            if (prevGroupNotif !== null) {
                const prevList = root.groupedMessages[prevGroupNotif.id]
                if (prevList && prevList.length > 0)
                    merged = prevList.slice()
                else if ((prevGroupNotif.body || "").length > 0)
                    merged = [prevGroupNotif.body]
                delete nextMsgs[prevGroupNotif.id]
            }
            if ((notification.body || "").length > 0)
                merged.push(notification.body)
            if (merged.length > 20)
                merged = merged.slice(merged.length - 20)
            nextMsgs[notification.id] = merged
            root.groupedMessages = nextMsgs
        }

        // Track in history unless transient
        if (!notification.transient) {
            const shouldCoalesceHistory = existingHistory !== null && existingHistory.id !== notification.id

            if (shouldCoalesceHistory) {
                const nextHistory = root.history.filter(n => n.id !== existingHistory.id && n.id !== notification.id)
                if (hasGroupKey) {
                    // Move updated thread to top of history (newest first)
                    nextHistory.unshift(notification)
                } else {
                    // Keep sync-hint notifications in place
                    const rebuilt = root.history.slice()
                    rebuilt[historyIdx] = notification
                    root.history = rebuilt
                    if (root.dnd || notification.lastGeneration)
                        root.markSuperseded(existingHistory)
                }
                if (hasGroupKey) {
                    root.history = nextHistory
                    if (root.dnd || notification.lastGeneration)
                        root.markSuperseded(existingHistory)
                }
            } else {
                root.history = [notification, ...root.history.filter(n => n.id !== notification.id)]
                if (!root.panelOpen && !notification.lastGeneration)
                    root.unreadCount += 1
            }
        }

        // Show/update floating popup unless DND is active or carried over from a previous reload
        if (!root.dnd && !notification.lastGeneration) {
            const shouldCoalescePopup = existingSlot !== null && existingSlotNotif !== null && existingSlotNotif.id !== notification.id

            if (shouldCoalescePopup) {
                // Update persistent slot in place -> zero flicker, timer restarts
                existingSlot.notification = notification
                existingSlot.updatedAt = now
                existingSlot.dismissing = false
                existingSlot.dismissHard = false
                existingSlot.restartTimer()

                const nextPopups = root.popups.slice()
                const oldPopupIdx = nextPopups.findIndex(n => n.id === existingSlotNotif.id)
                if (oldPopupIdx >= 0)
                    nextPopups[oldPopupIdx] = notification
                else
                    nextPopups.unshift(notification)
                root.popups = nextPopups

                root.markSuperseded(existingSlotNotif)
                if (existingHistory !== null && existingHistory.id !== existingSlotNotif.id && existingHistory.id !== notification.id)
                    root.markSuperseded(existingHistory)
            } else {
                const slotKey = hasSyncHint ? syncKey : (hasGroupKey ? groupKey : `id:${notification.id}`)
                const slot = popupSlotComponent.createObject(root, {
                    slotKey: slotKey,
                    notification: notification,
                    updatedAt: now
                })
                root.popupSlots = [slot, ...root.popupSlots]
                root.popups = [notification, ...root.popups.filter(n => n.id !== notification.id)]

                if (existingHistory !== null && existingHistory.id !== notification.id)
                    root.markSuperseded(existingHistory)
            }
        }

        notification.closed.connect(reason => {
            if (root.supersededIds[notification.id]) {
                const sup = Object.assign({}, root.supersededIds)
                delete sup[notification.id]
                root.supersededIds = sup
                return
            }
            root.removeFromPopups(notification.id)
            root.removeFromHistory(notification.id)
            if (root.replyFocusedId === notification.id)
                root.replyFocusedId = -1
            if (root.replyFocusRequestId === notification.id)
                root.replyFocusRequestId = -1
        })
    }

    function timestampFor(id) {
        return root.timestamps[id] || Date.now()
    }

    function removeFromPopups(id) {
        root.popups = root.popups.filter(n => n.id !== id)
        const kept = []
        for (let i = 0; i < root.popupSlots.length; i++) {
            const slot = root.popupSlots[i]
            if (slot.notification && slot.notification.id === id) {
                slot.destroy()
            } else {
                kept.push(slot)
            }
        }
        root.popupSlots = kept

        if (root.replyFocusedId === id)
            root.replyFocusedId = -1
        if (root.replyFocusRequestId === id)
            root.replyFocusRequestId = -1
    }

    function clearPopupSlots() {
        const old = root.popupSlots.slice()
        root.popupSlots = []
        root.popups = []
        for (let i = 0; i < old.length; i++) {
            old[i].destroy()
        }
    }

    function removeFromHistory(id) {
        root.history = root.history.filter(n => n.id !== id)
        if (root.unreadCount > root.history.length)
            root.unreadCount = root.history.length
        if (!root.popups.some(n => n.id === id))
            root.cleanupNotificationMeta(id)
    }

    function dismissPopup(notification) {
        if (!notification)
            return
        root.removeFromPopups(notification.id)
    }

    function dismissNotification(notification) {
        if (!notification)
            return
        root.removeFromPopups(notification.id)
        root.removeFromHistory(notification.id)
        notification.dismiss()
    }

    function invokeDefaultAndDismiss(notification) {
        if (!notification)
            return
        const actions = notification.actions
        if (actions && actions.length > 0) {
            let defaultAction = null
            for (let i = 0; i < actions.length; i++) {
                if (actions[i].identifier === "default") {
                    defaultAction = actions[i]
                    break
                }
            }
            if (defaultAction)
                defaultAction.invoke()
        }
        root.dismissNotification(notification)
    }

    function replyToNotification(notification, replyText) {
        if (!notification)
            return
        const trimmed = (replyText || "").trim()
        if (trimmed.length === 0)
            return
        notification.sendInlineReply(trimmed)
        root.replyFocusedId = -1
        root.replyFocusRequestId = -1
        root.dismissNotification(notification)
    }

    function clearAll() {
        const list = root.history.slice()
        root.clearPopupSlots()
        root.history = []
        root.coalesceKeys = ({})
        root.groupKeys = ({})
        root.groupedMessages = ({})
        root.unreadCount = 0
        root.replyFocusedId = -1
        root.replyFocusRequestId = -1
        for (let i = 0; i < list.length; i++) {
            list[i].dismiss()
        }
    }

    function toggleDnd() {
        root.dnd = !root.dnd
        if (root.dnd) {
            root.clearPopupSlots()
            root.replyFocusedId = -1
            root.replyFocusRequestId = -1
        }
    }

    function togglePanel() {
        root.panelOpen = !root.panelOpen
        if (root.panelOpen) {
            root.unreadCount = 0
            root.clearPopupSlots()
            root.replyFocusedId = -1
            root.replyFocusRequestId = -1
        }
    }

    function closePanel() {
        root.panelOpen = false
    }

    function smartAction() {
        if (root.panelOpen) {
            root.closePanel()
            return
        }

        if (root.popups.length > 0) {
            let replyPopup = null
            for (let i = 0; i < root.popups.length; i++) {
                if (root.popups[i].hasInlineReply) {
                    replyPopup = root.popups[i]
                    break
                }
            }

            if (replyPopup !== null) {
                if (root.replyFocusedId === replyPopup.id) {
                    root.replyFocusedId = -1
                    root.replyFocusRequestId = -1
                    root.dismissNotification(replyPopup)
                } else {
                    root.replyFocusedId = replyPopup.id
                    root.replyFocusRequestId = replyPopup.id
                }
                return
            }

            root.dismissNotification(root.popups[0])
            return
        }

        root.togglePanel()
    }

    function formatRelativeTime(epochMs) {
        const diffSec = Math.max(0, Math.floor((Date.now() - epochMs) / 1000))
        if (diffSec < 60)
            return "now"
        const diffMin = Math.floor(diffSec / 60)
        if (diffMin < 60)
            return `${diffMin}m`
        const diffHr = Math.floor(diffMin / 60)
        if (diffHr < 24)
            return `${diffHr}h`
        return `${Math.floor(diffHr / 24)}d`
    }

    IpcHandler {
        target: "notifications"

        function smartAction(): void {
            root.smartAction()
        }
        function togglePanel(): void {
            root.togglePanel()
        }
        function toggleDnd(): void {
            root.toggleDnd()
        }
        function clearAll(): void {
            root.clearAll()
        }
    }
}
