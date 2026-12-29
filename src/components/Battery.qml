import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import ".."

// Material Design 3 battery chip backed by UPower (zero polling, auto-hides on desktops)
Rectangle {
    id: root

    property real leftRadius: Theme.chipHeight / 2
    property real rightRadius: Theme.chipHeight / 2

    readonly property var device: UPower.displayDevice
    readonly property bool hasBattery: device !== null && device.ready && device.isLaptopBattery
    readonly property int percent: hasBattery ? Math.max(0, Math.min(100, Math.round(device.percentage * 100))) : 0
    readonly property bool charging: hasBattery && (device.state === UPowerDeviceState.Charging || device.state === UPowerDeviceState.FullyCharged || device.state === UPowerDeviceState.PendingCharge)
    readonly property bool low: hasBattery && !charging && percent <= 20
    readonly property string iconName: {
        if (!hasBattery)
            return "battery_unknown"
        if (charging)
            return "battery_charging_full"
        if (percent <= 10)
            return "battery_alert"
        if (percent >= 90)
            return "battery_full"
        if (percent >= 70)
            return "battery_6_bar"
        if (percent >= 55)
            return "battery_5_bar"
        if (percent >= 40)
            return "battery_4_bar"
        if (percent >= 25)
            return "battery_3_bar"
        if (percent >= 12)
            return "battery_2_bar"
        return "battery_1_bar"
    }

    visible: hasBattery
    implicitHeight: Theme.chipHeight
    implicitWidth: row.implicitWidth + 20
    topLeftRadius: leftRadius
    bottomLeftRadius: leftRadius
    topRightRadius: rightRadius
    bottomRightRadius: rightRadius
    color: {
        if (root.low)
            return Theme.errorContainer
        if (root.charging)
            return Theme.primaryContainer
        return Theme.surfaceContainerHigh
    }

    Behavior on topLeftRadius {
        NumberAnimation {
            duration: Theme.animFast
            easing.type: Easing.OutCubic
        }
    }
    Behavior on bottomLeftRadius {
        NumberAnimation {
            duration: Theme.animFast
            easing.type: Easing.OutCubic
        }
    }
    Behavior on topRightRadius {
        NumberAnimation {
            duration: Theme.animFast
            easing.type: Easing.OutCubic
        }
    }
    Behavior on bottomRightRadius {
        NumberAnimation {
            duration: Theme.animFast
            easing.type: Easing.OutCubic
        }
    }
    Behavior on implicitWidth {
        NumberAnimation {
            duration: Theme.animNormal
            easing.type: Easing.OutCubic
        }
    }
    Behavior on color {
        ColorAnimation {
            duration: Theme.animFast
            easing.type: Easing.OutCubic
        }
    }

    // M3 State Layer
    Rectangle {
        anchors.fill: parent
        topLeftRadius: root.topLeftRadius
        bottomLeftRadius: root.bottomLeftRadius
        topRightRadius: root.topRightRadius
        bottomRightRadius: root.bottomRightRadius
        color: {
            if (root.low)
                return Theme.on_error_container
            if (root.charging)
                return Theme.on_primary_container
            return Theme.on_surface
        }
        opacity: area.containsMouse ? Theme.stateHover : 0
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.animFast
            }
        }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 4

        Text {
            text: root.iconName
            color: {
                if (root.low)
                    return Theme.on_error_container
                if (root.charging)
                    return Theme.on_primary_container
                return Theme.primary
            }
            font.family: Theme.iconFontFamily
            font.pixelSize: Theme.iconSize

            Behavior on color {
                ColorAnimation {
                    duration: Theme.animFast
                    easing.type: Easing.OutCubic
                }
            }
        }

        Text {
            text: `${root.percent}%`
            color: {
                if (root.low)
                    return Theme.on_error_container
                if (root.charging)
                    return Theme.on_primary_container
                return Theme.on_surface
            }
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLabelMedium
            font.weight: Font.Medium
            font.features: ({
                    "tnum": 1
                })

            Behavior on color {
                ColorAnimation {
                    duration: Theme.animFast
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }
}
