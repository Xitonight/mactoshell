import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."

// Native desktop wallpaper rendered on WlrLayer.Background (replaces awww/swww/hyprpaper).
// Uses a two-buffer crossfade for smooth, flicker-free transitions and sits at 0% CPU when idle.
Scope {
    Variants {
        model: Quickshell.screens

        // qmllint disable uncreatable-type
        PanelWindow {
            id: bgWindow
            required property var modelData
            screen: modelData

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            color: Theme.surfaceContainerLowest

            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "quickshell-background"
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            property bool showingA: true
            property string activeUrl: Wallpaper.imageUrl

            function loadUrl(url) {
                if (url === "") {
                    imageA.opacity = 0
                    imageB.opacity = 0
                    return
                }

                // Target the currently hidden buffer so the visible image stays intact while loading
                if (bgWindow.showingA) {
                    if (imageB.source.toString() === url && imageB.status === Image.Ready) {
                        bgWindow.showingA = false
                    } else {
                        imageB.source = url
                    }
                } else {
                    if (imageA.source.toString() === url && imageA.status === Image.Ready) {
                        bgWindow.showingA = true
                    } else {
                        imageA.source = url
                    }
                }
            }

            Component.onCompleted: {
                if (Wallpaper.imageUrl !== "") {
                    imageA.source = Wallpaper.imageUrl
                    bgWindow.showingA = true
                }
            }

            Connections {
                target: Wallpaper
                function onImageUrlChanged() {
                    bgWindow.activeUrl = Wallpaper.imageUrl
                    bgWindow.loadUrl(Wallpaper.imageUrl)
                }
            }

            Image {
                id: imageA
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                smooth: true
                opacity: (bgWindow.showingA && status === Image.Ready && Wallpaper.imageUrl !== "") ? 1 : 0

                onStatusChanged: {
                    if (status === Image.Ready && source.toString() === Wallpaper.imageUrl)
                        bgWindow.showingA = true
                }

                // Release decoded texture once faded out so only one wallpaper stays resident per screen
                onOpacityChanged: {
                    if (opacity === 0 && !bgWindow.showingA && source.toString() !== Wallpaper.imageUrl)
                        source = ""
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.wallpaperFadeDuration
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Image {
                id: imageB
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                smooth: true
                opacity: (!bgWindow.showingA && status === Image.Ready && Wallpaper.imageUrl !== "") ? 1 : 0

                onStatusChanged: {
                    if (status === Image.Ready && source.toString() === Wallpaper.imageUrl)
                        bgWindow.showingA = false
                }

                // Release decoded texture once faded out so only one wallpaper stays resident per screen
                onOpacityChanged: {
                    if (opacity === 0 && bgWindow.showingA && source.toString() !== Wallpaper.imageUrl)
                        source = ""
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.wallpaperFadeDuration
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }
    }
}
