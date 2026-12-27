import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import ".."

RowLayout {
    id: root

    spacing: 6
    visible: SystemTray.items.values.length > 0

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
