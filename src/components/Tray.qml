import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import ".."

Rectangle {
    id: root

    // Map common StatusNotifier apps to Material Symbols ligatures; unknown apps fall back to IconImage
    function materialIconFor(item) {
        const key = `${item.id || ""} ${item.title || ""} ${item.tooltipTitle || ""}`.toLowerCase()
        const rules = [
            {
                match: ["telegram", "ayugram"],
                icon: "send"
            },
            {
                match: ["discord", "vesktop", "webcord"],
                icon: "forum"
            },
            {
                match: ["slack"],
                icon: "tag"
            },
            {
                match: ["spotify", "music"],
                icon: "music_note"
            },
            {
                match: ["steam"],
                icon: "sports_esports"
            },
            {
                match: ["obs"],
                icon: "videocam"
            },
            {
                match: ["blueman", "bluetooth"],
                icon: "bluetooth"
            },
            {
                match: ["nm-applet", "network"],
                icon: "wifi"
            },
            {
                match: ["flameshot", "screenshot"],
                icon: "screenshot_region"
            },
            {
                match: ["syncthing"],
                icon: "sync"
            },
            {
                match: ["nextcloud", "owncloud", "dropbox"],
                icon: "cloud_done"
            },
            {
                match: ["bitwarden", "keepass", "1password"],
                icon: "key"
            },
            {
                match: ["kdeconnect"],
                icon: "smartphone"
            },
            {
                match: ["redshift", "gammastep", "wlsunset", "hyprsunset", "night"],
                icon: "dark_mode"
            },
            {
                match: ["tailscale", "wireguard", "mullvad", "protonvpn", "vpn"],
                icon: "vpn_key"
            },
            {
                match: ["qbittorrent", "transmission", "deluge"],
                icon: "download"
            },
            {
                match: ["easyeffects", "pavucontrol", "volume"],
                icon: "equalizer"
            },
            {
                match: ["fcitx", "ibus", "keyboard"],
                icon: "keyboard"
            },
            {
                match: ["solaar", "logitech", "mouse"],
                icon: "mouse"
            },
            {
                match: ["udiskie", "usb"],
                icon: "usb"
            }
        ]
        for (const rule of rules) {
            for (const token of rule.match) {
                if (key.indexOf(token) !== -1)
                    return rule.icon
            }
        }
        return ""
    }

    visible: SystemTray.items.values.length > 0
    implicitHeight: Theme.chipHeight
    implicitWidth: row.implicitWidth + 12
    radius: Theme.cornerFull
    color: Theme.surfaceContainerHigh

    Behavior on implicitWidth {
        NumberAnimation {
            duration: Theme.animNormal
            easing.type: Easing.OutCubic
        }
    }
    Behavior on color {
        ColorAnimation {
            duration: Theme.animColor
            easing.type: Easing.OutCubic
        }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 2

        Repeater {
            model: SystemTray.items

            delegate: Item {
                id: trayDelegate
                required property SystemTrayItem modelData

                readonly property string mappedIcon: root.materialIconFor(modelData)

                implicitWidth: 30
                implicitHeight: 30

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.cornerFull
                    color: Theme.on_surface
                    opacity: trayArea.pressed ? Theme.statePressed : (trayArea.containsMouse ? Theme.stateHover : 0)
                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.animFast
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: trayDelegate.mappedIcon.length > 0
                    text: trayDelegate.mappedIcon
                    color: trayArea.containsMouse ? Theme.primary : Theme.on_surface_variant
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.iconSize - 1

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.animFast
                        }
                    }
                }

                IconImage {
                    anchors.centerIn: parent
                    visible: trayDelegate.mappedIcon.length === 0
                    width: 18
                    height: 18
                    source: trayDelegate.modelData.icon
                    asynchronous: true
                }

                MouseArea {
                    id: trayArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.LeftButton) {
                            trayDelegate.modelData.activate()
                        } else if (mouse.button === Qt.RightButton && trayDelegate.modelData.hasMenu) {
                            trayDelegate.modelData.display(trayDelegate.QsWindow.window, trayDelegate.mapToItem(null, 0, trayDelegate.height).x, trayDelegate.mapToItem(null, 0, trayDelegate.height).y)
                        }
                    }
                }
            }
        }
    }
}
