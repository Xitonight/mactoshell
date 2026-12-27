import QtQuick
import Quickshell.Hyprland
import ".."

Item {
    id: root

    readonly property var toplevel: Hyprland.activeToplevel
    readonly property string titleText: toplevel && toplevel.title ? toplevel.title.trim() : ""

    visible: titleText.length > 0
    implicitWidth: Math.min(label.implicitWidth, 280)
    implicitHeight: label.implicitHeight

    Text {
        id: label
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        text: root.titleText
        color: Theme.on_surface_variant
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLabelLarge
        font.weight: Font.Medium
        elide: Text.ElideRight
    }
}
