pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // User config takes precedence over NixOS system-level /etc config
    readonly property string xdgConfigHome: Quickshell.env("XDG_CONFIG_HOME") || `${Quickshell.env("HOME")}/.config`
    readonly property string userConfigPath: `${xdgConfigHome}/mactoshell/whichkey.json`
    readonly property string systemConfigPath: "/etc/mactoshell/whichkey.json"

    property bool userConfigLoaded: false
    property string userConfigText: ""
    property string systemConfigText: ""
    property string configError: ""
    property bool hasConfigFile: false

    // Parsed config (defaults to bottom-right Pixel / M3 Expressive floating sheet)
    property var config: ({
            title: "Shortcuts",
            icon: "",
            position: "bottom-right",
            scrim: false,
            columns: 0,
            items: []
        })

    // Named submenus indexed by item.id so IPC can jump straight to a submenu
    property var namedMenus: ({})

    // Runtime overlay state
    property bool shown: false
    property var stack: []            // Array of { title, icon, items }
    property int navDirection: 0      // 1 = forward, -1 = backward, 0 = initial open
    property int navSerial: 0         // Increments on navigation to trigger transition animations
    property string activeKey: ""     // Briefly highlights the pressed/clicked keycap
    property var pendingItem: null    // Item waiting for keycap pop delay (mouse clicks / quick taps)
    property var pressedItem: null    // Item currently held down via keyboard (fires on release)
    property double pressedAt: 0      // Timestamp of key press for minimum visual feedback duration
    readonly property int minPressMs: 85

    readonly property var currentNode: stack.length > 0 ? stack[stack.length - 1] : {
        title: config.title || "Shortcuts",
        icon: config.icon || "",
        items: Array.isArray(config.items) ? config.items : []
    }
    readonly property var currentItems: currentNode && Array.isArray(currentNode.items) ? currentNode.items : []
    readonly property bool canGoBack: stack.length > 1
    readonly property string position: {
        const p = String(config.position || "bottom-right").toLowerCase()
        if (p === "center" || p === "bottom-center" || p === "top-center")
            return p
        return "bottom-right"
    }
    readonly property bool scrimEnabled: config.scrim === true

    // 0 means auto (1-3 columns based on item count)
    readonly property int effectiveColumns: {
        const n = currentItems.length
        const configured = Number(config.columns)
        if (!isNaN(configured) && configured >= 1 && configured <= 4)
            return Math.min(Math.round(configured), Math.max(1, n))
        if (n <= 4)
            return 1
        if (n <= 10)
            return 2
        return 3
    }

    function indexNamedMenus(items, outMap) {
        if (!Array.isArray(items))
            return
        for (let i = 0; i < items.length; i++) {
            const item = items[i]
            if (!item || typeof item !== "object")
                continue
            if (typeof item.id === "string" && item.id.length > 0 && Array.isArray(item.submenu)) {
                outMap[item.id] = {
                    title: item.desc || item.title || item.id,
                    icon: item.icon || "",
                    items: item.submenu
                }
            }
            if (Array.isArray(item.submenu))
                root.indexNamedMenus(item.submenu, outMap)
        }
    }

    function applyConfigText(jsonText, sourceLabel) {
        if (!jsonText || jsonText.trim().length === 0) {
            root.configError = `${sourceLabel} is empty`
            return
        }
        try {
            const parsed = JSON.parse(jsonText)
            if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
                root.configError = `${sourceLabel}: root value must be a JSON object`
                return
            }
            const nextConfig = {
                title: typeof parsed.title === "string" && parsed.title.length > 0 ? parsed.title : "Shortcuts",
                icon: typeof parsed.icon === "string" ? parsed.icon : "",
                position: typeof parsed.position === "string" ? parsed.position : "bottom-right",
                scrim: parsed.scrim === true,
                columns: typeof parsed.columns === "number" ? parsed.columns : 0,
                items: Array.isArray(parsed.items) ? parsed.items : []
            }
            const nextNamed = {}
            root.indexNamedMenus(nextConfig.items, nextNamed)
            if (parsed.menus && typeof parsed.menus === "object" && !Array.isArray(parsed.menus)) {
                const keys = Object.keys(parsed.menus)
                for (let i = 0; i < keys.length; i++) {
                    const id = keys[i]
                    const menu = parsed.menus[id]
                    if (menu && typeof menu === "object" && Array.isArray(menu.items)) {
                        nextNamed[id] = {
                            title: menu.title || menu.desc || id,
                            icon: menu.icon || "",
                            items: menu.items
                        }
                        root.indexNamedMenus(menu.items, nextNamed)
                    }
                }
            }

            root.config = nextConfig
            root.namedMenus = nextNamed
            root.configError = ""
            root.hasConfigFile = true

            // Keep open menu synced with reloaded config
            if (root.shown) {
                root.stack = [
                    {
                        title: nextConfig.title,
                        icon: nextConfig.icon,
                        items: nextConfig.items
                    }
                ]
                root.navDirection = 0
                root.navSerial += 1
            }
        } catch (err) {
            root.configError = `${sourceLabel}: ${err.message || err}`
            console.warn("WhichKey: failed to parse config:", root.configError)
        }
    }

    function selectActiveConfig() {
        if (root.userConfigLoaded && root.userConfigText.length > 0) {
            root.applyConfigText(root.userConfigText, root.userConfigPath)
            return
        }
        if (root.systemConfigText.length > 0) {
            root.applyConfigText(root.systemConfigText, root.systemConfigPath)
            return
        }
        root.hasConfigFile = false
        root.configError = ""
    }

    function reload() {
        userConfigFile.reload()
        systemConfigFile.reload()
    }

    function open(menuId) {
        let startNode = {
            title: root.config.title || "Shortcuts",
            icon: root.config.icon || "",
            items: Array.isArray(root.config.items) ? root.config.items : []
        }

        if (typeof menuId === "string" && menuId.length > 0 && root.namedMenus[menuId]) {
            startNode = root.namedMenus[menuId]
        }

        actionTimer.stop()
        clearKeyTimer.stop()
        root.pendingItem = null
        root.pressedItem = null
        root.activeKey = ""
        root.stack = [startNode]
        root.navDirection = 0
        root.navSerial += 1
        root.shown = true
    }

    function close() {
        actionTimer.stop()
        clearKeyTimer.stop()
        root.pendingItem = null
        root.pressedItem = null
        root.activeKey = ""
        root.shown = false
    }

    function toggle(menuId) {
        if (root.shown)
            root.close()
        else
            root.open(menuId)
    }

    function goBack() {
        if (root.stack.length <= 1) {
            root.close()
            return
        }
        root.activeKey = ""
        root.pendingItem = null
        root.pressedItem = null
        actionTimer.stop()
        clearKeyTimer.stop()
        root.stack = root.stack.slice(0, root.stack.length - 1)
        root.navDirection = -1
        root.navSerial += 1
    }

    function jumpToDepth(index) {
        if (index < 0 || index >= root.stack.length - 1)
            return
        root.activeKey = ""
        root.pendingItem = null
        root.pressedItem = null
        actionTimer.stop()
        clearKeyTimer.stop()
        root.stack = root.stack.slice(0, index + 1)
        root.navDirection = -1
        root.navSerial += 1
    }

    function executeCommand(cmd) {
        if (typeof cmd !== "string" || cmd.trim().length === 0)
            return
        Quickshell.execDetached(["sh", "-c", cmd])
    }

    function performItemAction(item) {
        if (!item)
            return
        if (Array.isArray(item.submenu)) {
            // Clear activeKey BEFORE swapping stack so a child item sharing the
            // same key (e.g. Record -> Region both on "r") never spawns activated.
            root.activeKey = ""
            root.stack = [...root.stack,
                {
                    title: item.desc || item.title || item.key || "Menu",
                    icon: item.icon || "",
                    items: item.submenu
                }
            ]
            root.navDirection = 1
            root.navSerial += 1
            return
        }

        if (typeof item.cmd === "string" && item.cmd.trim().length > 0) {
            root.executeCommand(item.cmd)
        }

        if (item.keepOpen === true) {
            if (root.activeKey.length > 0)
                clearKeyTimer.restart()
        } else {
            root.close()
        }
    }

    function triggerItem(item) {
        if (!item)
            return
        root.activeKey = String(item.key || "")
        root.pendingItem = item
        actionTimer.interval = root.minPressMs
        actionTimer.restart()
    }

    function normalizeKeyEvent(event) {
        if (!event)
            return ""
        switch (event.key) {
        case Qt.Key_Space:
            return "Space"
        case Qt.Key_Return:
        case Qt.Key_Enter:
            return "Return"
        case Qt.Key_Tab:
            return "Tab"
        case Qt.Key_Backtab:
            return "Shift+Tab"
        case Qt.Key_Left:
            return "Left"
        case Qt.Key_Right:
            return "Right"
        case Qt.Key_Up:
            return "Up"
        case Qt.Key_Down:
            return "Down"
        case Qt.Key_Delete:
            return "Delete"
        case Qt.Key_Home:
            return "Home"
        case Qt.Key_End:
            return "End"
        case Qt.Key_PageUp:
            return "PageUp"
        case Qt.Key_PageDown:
            return "PageDown"
        default:
            break
        }
        if (event.key >= Qt.Key_F1 && event.key <= Qt.Key_F12) {
            return `F${event.key - Qt.Key_F1 + 1}`
        }
        // Resolve ASCII letters and digits from event.key directly so stale Wayland/XKB
        // modifier state (e.g. right after SUPER+Space) never leaves event.text empty.
        if (event.key >= Qt.Key_A && event.key <= Qt.Key_Z) {
            const ch = String.fromCharCode(event.key)
            return (event.modifiers & Qt.ShiftModifier) ? ch : ch.toLowerCase()
        }
        if (event.key >= Qt.Key_0 && event.key <= Qt.Key_9 && !(event.modifiers & Qt.ShiftModifier)) {
            return String.fromCharCode(event.key)
        }
        if (typeof event.text === "string" && event.text.length > 0) {
            return event.text
        }
        return ""
    }

    function displayKeyLabel(keyStr) {
        const k = String(keyStr || "")
        switch (k) {
        case "Space":
        case " ":
            return "SPC"
        case "Return":
        case "Enter":
            return "RET"
        case "Tab":
            return "TAB"
        case "Left":
            return "←"
        case "Right":
            return "→"
        case "Up":
            return "↑"
        case "Down":
            return "↓"
        case "Delete":
            return "DEL"
        default:
            return k
        }
    }

    function keyMatchesItem(item, keyStr) {
        if (!item || typeof item.key !== "string" || keyStr.length === 0)
            return false
        return item.key === keyStr || (item.key === " " && keyStr === "Space") || (item.key === "Enter" && keyStr === "Return")
    }

    function handleKeyEvent(event) {
        if (!event || !root.shown)
            return false

        if (event.isAutoRepeat) {
            event.accepted = true
            return true
        }

        if (event.key === Qt.Key_Escape) {
            event.accepted = true
            root.close()
            return true
        }

        if (event.key === Qt.Key_Backspace) {
            event.accepted = true
            if (root.canGoBack)
                root.goBack()
            else
                root.close()
            return true
        }

        const keyStr = root.normalizeKeyEvent(event)
        if (keyStr.length === 0)
            return false

        const items = root.currentItems
        for (let i = 0; i < items.length; i++) {
            const item = items[i]
            if (root.keyMatchesItem(item, keyStr)) {
                event.accepted = true
                actionTimer.stop()
                clearKeyTimer.stop()
                root.pendingItem = null
                root.pressedItem = item
                root.pressedAt = Date.now()
                root.activeKey = String(item.key)
                return true
            }
        }
        return false
    }

    function handleKeyReleaseEvent(event) {
        if (!event || !root.shown || !root.pressedItem)
            return false

        if (event.isAutoRepeat) {
            event.accepted = true
            return true
        }

        const keyStr = root.normalizeKeyEvent(event)
        if (!root.keyMatchesItem(root.pressedItem, keyStr))
            return false

        event.accepted = true
        const item = root.pressedItem
        root.pressedItem = null

        const remaining = root.minPressMs - (Date.now() - root.pressedAt)
        if (remaining > 0) {
            root.pendingItem = item
            actionTimer.interval = Math.ceil(remaining)
            actionTimer.restart()
        } else {
            root.activeKey = ""
            root.performItemAction(item)
        }
        return true
    }

    // Short delay so the pressed keycap feedback is visibly crisp before close/descend
    Timer {
        id: actionTimer
        interval: root.minPressMs
        repeat: false
        onTriggered: {
            const item = root.pendingItem
            root.pendingItem = null
            root.activeKey = ""
            root.performItemAction(item)
        }
    }

    Timer {
        id: clearKeyTimer
        interval: 110
        repeat: false
        onTriggered: root.activeKey = ""
    }

    FileView {
        id: userConfigFile
        path: root.userConfigPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            root.userConfigLoaded = true
            root.userConfigText = text()
            root.selectActiveConfig()
        }
        onLoadFailed: err => {
            root.userConfigLoaded = false
            root.userConfigText = ""
            root.selectActiveConfig()
        }
    }

    FileView {
        id: systemConfigFile
        path: root.systemConfigPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            root.systemConfigText = text()
            root.selectActiveConfig()
        }
        onLoadFailed: err => {
            root.systemConfigText = ""
            root.selectActiveConfig()
        }
    }

    IpcHandler {
        target: "whichkey"

        function toggle(): void {
            root.toggle("")
        }
        function open(menuId: string): void {
            root.open(menuId)
        }
        function close(): void {
            root.close()
        }
        function reload(): void {
            root.reload()
        }
    }
}
