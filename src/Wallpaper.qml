pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string cacheDir: `${Quickshell.env("HOME")}/.cache/quickshell`
    readonly property string statePath: `${cacheDir}/wallpaper`

    property string currentPath: ""
    readonly property string imageUrl: toFileUrl(currentPath)

    function normalizePath(rawPath) {
        if (!rawPath)
            return ""
        let cleaned = rawPath.trim()
        if (cleaned.startsWith("file://"))
            cleaned = cleaned.slice(7)
        if (cleaned.startsWith("~/"))
            cleaned = `${Quickshell.env("HOME")}/${cleaned.slice(2)}`
        return cleaned
    }

    function toFileUrl(path) {
        if (!path || path.length === 0)
            return ""
        if (path.startsWith("file://"))
            return path
        // Encode spaces and reserved URI characters while keeping slashes intact
        return "file://" + path.split("/").map(encodeURIComponent).join("/")
    }

    function applyPath(rawText) {
        const next = normalizePath(rawText)
        if (next !== root.currentPath)
            root.currentPath = next
    }

    function persistPath(path) {
        persistProcess.command = ["sh", "-c", "mkdir -p \"$1\" && printf '%s\\n' \"$2\" > \"$3\"", "--", root.cacheDir, path, root.statePath]
        persistProcess.running = true
    }

    function set(rawPath) {
        const next = normalizePath(rawPath)
        root.currentPath = next
        persistPath(next)
    }

    function clear() {
        root.currentPath = ""
        persistPath("")
    }

    function reload() {
        wallpaperFile.reload()
    }

    FileView {
        id: wallpaperFile
        path: root.statePath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.applyPath(text())
        onLoadFailed: err => {
        // Silently keep empty state until a wallpaper is set
        }
    }

    Process {
        id: persistProcess
    }

    IpcHandler {
        target: "wallpaper"

        function set(path: string): void {
            root.set(path)
        }

        function clear(): void {
            root.clear()
        }

        function reload(): void {
            root.reload()
        }

        function get(): string {
            return root.currentPath
        }
    }
}
