import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import ".."

Rectangle {
    id: root

    visible: SystemTray.items.values.length > 0
    implicitHeight: Theme.chipHeight
    implicitWidth: row.implicitWidth + 12
    radius: Theme.cornerFull
    color: Theme.surfaceContainerHigh
    border.width: 1
    border.color: Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, 0.30)

    Behavior on implicitWidth {
        NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
    }
    Behavior on color {
        ColorAnimation { duration: Theme.animColor; easing.type: Easing.OutCubic }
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

                implicitWidth: 30
                implicitHeight: 30

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.cornerFull
                    color: Theme.on_surface
                    opacity: trayArea.pressed ? Theme.statePressed : (trayArea.containsMouse ? Theme.stateHover : 0)
                    Behavior on opacity {
                        NumberAnimation { duration: Theme.animFast }
                    }
                }

                IconImage {
                    anchors.centerIn: parent
                    width: 20
                    height: 20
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
                            trayDelegate.modelData.activate();
                        } else if (mouse.button === Qt.RightButton && trayDelegate.modelData.hasMenu) {
                            trayDelegate.modelData.display(
                                trayDelegate.QsWindow.window,
                                trayDelegate.mapToItem(null, 0, trayDelegate.height).x,
                                trayDelegate.mapToItem(null, 0, trayDelegate.height).y
                            );
                        }
                    }
                }
            }
        }
    }
}
