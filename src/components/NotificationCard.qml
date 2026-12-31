import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import ".."

// Shared Material Design 3 notification card used by both popups and Notification Center
Rectangle {
    id: root

    required property var notification
    property bool isPopup: false
    property bool isHovered: cardHover.hovered
    property bool isReplying: replyInput.activeFocus

    readonly property bool isCritical: notification !== null && notification.urgency === NotificationUrgency.Critical
    readonly property string timeLabel: notification ? Notifications.formatRelativeTime(Notifications.timestampFor(notification.id)) : ""
    readonly property var groupedMessages: notification ? Notifications.messagesFor(notification.id) : []
    readonly property int messageCount: groupedMessages.length
    readonly property int maxVisibleMessages: 5
    readonly property int hiddenMessageCount: Math.max(0, messageCount - maxVisibleMessages)
    readonly property var visibleMessages: hiddenMessageCount > 0 ? groupedMessages.slice(messageCount - maxVisibleMessages) : groupedMessages

    signal requestDismiss

    implicitWidth: isPopup ? Theme.notifWidth : Theme.notifCenterWidth - 24
    implicitHeight: mainCol.implicitHeight + 32
    radius: Theme.cornerLg

    color: isPopup ? Theme.surfaceContainerHigh : Theme.surfaceContainer
    border.width: isCritical ? 1.5 : 1
    border.color: isCritical ? Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.8) : Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, Theme.borderAlpha)

    Behavior on color {
        ColorAnimation {
            duration: Theme.animColor
            easing.type: Easing.OutCubic
        }
    }

    // React to smart Super + N reply focus request
    Connections {
        target: Notifications
        function onReplyFocusRequestIdChanged() {
            if (root.isPopup && root.notification && Notifications.replyFocusRequestId === root.notification.id && root.notification.hasInlineReply) {
                replyInput.forceActiveFocus()
            }
        }
    }

    Component.onCompleted: {
        if (root.isPopup && root.notification && Notifications.replyFocusRequestId === root.notification.id && root.notification.hasInlineReply) {
            replyInput.forceActiveFocus()
        }
    }

    // M3 State Layer on card hover
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.isCritical ? Theme.error : Theme.on_surface
        opacity: cardClickArea.pressed ? Theme.statePressed : (cardHover.hovered ? Theme.stateHover : 0)
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.animFast
                easing.type: Easing.OutCubic
            }
        }
    }

    HoverHandler {
        id: cardHover
    }

    // Click card body to invoke default action and dismiss
    MouseArea {
        id: cardClickArea
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (root.notification)
                Notifications.invokeDefaultAndDismiss(root.notification)
        }
    }

    ColumnLayout {
        id: mainCol
        anchors.fill: parent
        anchors.margins: 16
        spacing: 10

        // --- Header: Icon + App Name + Timestamp + Close ---
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            // App icon or fallback bell glyph
            Item {
                implicitWidth: 28
                implicitHeight: 28
                Layout.alignment: Qt.AlignVCenter

                readonly property string iconSource: {
                    if (!root.notification)
                        return ""
                    if (root.notification.appIcon && root.notification.appIcon.length > 0)
                        return root.notification.appIcon
                    return ""
                }

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.cornerFull
                    color: root.isCritical ? Theme.errorContainer : Theme.secondaryContainer
                    visible: parent.iconSource.length === 0

                    Text {
                        anchors.centerIn: parent
                        text: root.isCritical ? "error" : "notifications"
                        color: root.isCritical ? Theme.on_error_container : Theme.on_secondary_container
                        font.family: Theme.iconFontFamily
                        font.pixelSize: 16
                    }
                }

                IconImage {
                    anchors.fill: parent
                    visible: parent.iconSource.length > 0
                    source: parent.iconSource.length > 0 ? Quickshell.iconPath(parent.iconSource, true) : ""
                    asynchronous: true
                }
            }

            Text {
                Layout.fillWidth: true
                text: root.notification && root.notification.appName ? root.notification.appName : "Notification"
                color: root.isCritical ? Theme.error : Theme.on_surface_variant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.notifFontSizeMeta
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            Rectangle {
                visible: root.messageCount > 1
                implicitHeight: 20
                implicitWidth: Math.max(20, groupCountText.implicitWidth + 10)
                radius: Theme.cornerFull
                color: root.isCritical ? Theme.errorContainer : Theme.secondaryContainer

                Text {
                    id: groupCountText
                    anchors.centerIn: parent
                    text: root.messageCount
                    color: root.isCritical ? Theme.on_error_container : Theme.on_secondary_container
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLabelSmall
                    font.weight: Font.DemiBold
                    font.features: ({
                            "tnum": 1
                        })
                }
            }

            Text {
                text: root.timeLabel
                color: Theme.outline
                font.family: Theme.fontFamily
                font.pixelSize: Theme.notifFontSizeMeta
                font.weight: Font.Medium
            }

            Rectangle {
                implicitWidth: 32
                implicitHeight: 32
                radius: Theme.cornerFull
                color: closeArea.containsMouse ? Qt.rgba(Theme.on_surface.r, Theme.on_surface.g, Theme.on_surface.b, Theme.stateHover) : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "close"
                    color: Theme.on_surface_variant
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.notifIconSize
                }

                MouseArea {
                    id: closeArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        mouse.accepted = true
                        root.requestDismiss()
                    }
                }
            }
        }

        // --- Body: Summary + Body + Optional Thumbnail ---
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Text {
                    Layout.fillWidth: true
                    visible: root.notification && (root.notification.summary || "").length > 0
                    text: root.notification ? root.notification.summary : ""
                    color: Theme.on_surface
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.notifFontSizeTitle
                    font.weight: Font.DemiBold
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.messageCount <= 1 && root.notification && (root.notification.body || "").length > 0
                    text: root.notification ? root.notification.body : ""
                    textFormat: Text.StyledText
                    color: Theme.on_surface_variant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.notifFontSizeBody
                    font.weight: Font.Normal
                    wrapMode: Text.Wrap
                    maximumLineCount: 5
                    elide: Text.ElideRight
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.messageCount > 1
                    spacing: 3

                    Text {
                        Layout.fillWidth: true
                        visible: root.hiddenMessageCount > 0
                        text: `+${root.hiddenMessageCount} earlier`
                        color: Theme.outline
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLabelSmall
                        font.weight: Font.Medium
                    }

                    Repeater {
                        model: root.visibleMessages

                        delegate: Text {
                            id: msgLine
                            required property var modelData
                            required property int index

                            readonly property bool isLatest: index === root.visibleMessages.length - 1

                            Layout.fillWidth: true
                            text: String(modelData)
                            textFormat: Text.StyledText
                            color: isLatest ? Theme.on_surface : Theme.on_surface_variant
                            opacity: isLatest ? 1.0 : 0.85
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.notifFontSizeBody
                            font.weight: Font.Normal
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            Image {
                visible: root.notification && (root.notification.image || "").length > 0
                Layout.preferredWidth: 64
                Layout.preferredHeight: 64
                Layout.alignment: Qt.AlignTop
                source: root.notification && root.notification.image ? root.notification.image : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true
            }
        }

        // --- Action Buttons Row ---
        Flow {
            Layout.fillWidth: true
            spacing: 8
            visible: root.notification && root.notification.actions && root.notification.actions.length > 0

            Repeater {
                model: root.notification ? root.notification.actions : []

                delegate: Rectangle {
                    id: actionBtn
                    required property var modelData

                    implicitHeight: 34
                    implicitWidth: Math.min(actionText.implicitWidth + 24, 200)
                    radius: Theme.cornerFull
                    color: Theme.secondaryContainer

                    Rectangle {
                        anchors.fill: parent
                        radius: actionBtn.radius
                        color: Theme.on_secondary_container
                        opacity: actionArea.pressed ? Theme.statePressed : (actionArea.containsMouse ? Theme.stateHover : 0)
                        Behavior on opacity {
                            NumberAnimation {
                                duration: Theme.animFast
                            }
                        }
                    }

                    Text {
                        id: actionText
                        anchors.centerIn: parent
                        text: actionBtn.modelData.text || actionBtn.modelData.identifier
                        color: Theme.on_secondary_container
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.notifFontSizeMeta
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }

                    MouseArea {
                        id: actionArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            mouse.accepted = true
                            actionBtn.modelData.invoke()
                            if (root.notification)
                                Notifications.dismissNotification(root.notification)
                        }
                    }
                }
            }
        }

        // --- Compact Inline Reply Input ---
        Rectangle {
            id: replyContainer
            Layout.fillWidth: true
            implicitHeight: 42
            radius: Theme.cornerFull
            visible: root.notification && root.notification.hasInlineReply
            color: Theme.surfaceContainerHighest
            border.width: replyInput.activeFocus ? 1.5 : 1
            border.color: replyInput.activeFocus ? Theme.primary : Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, Theme.borderAlpha)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 5
                spacing: 6

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        visible: replyInput.text.length === 0
                        text: root.notification && root.notification.inlineReplyPlaceholder ? root.notification.inlineReplyPlaceholder : "Reply..."
                        color: Theme.outline
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.notifFontSizeBody
                        elide: Text.ElideRight
                    }

                    TextInput {
                        id: replyInput
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        color: Theme.on_surface
                        selectionColor: Theme.primaryContainer
                        selectedTextColor: Theme.on_primary_container
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.notifFontSizeBody
                        clip: true

                        onActiveFocusChanged: {
                            if (!root.notification)
                                return
                            if (activeFocus) {
                                Notifications.replyFocusedId = root.notification.id
                            } else if (Notifications.replyFocusedId === root.notification.id) {
                                Notifications.replyFocusedId = -1
                                if (Notifications.replyFocusRequestId === root.notification.id)
                                    Notifications.replyFocusRequestId = -1
                            }
                        }

                        Keys.onReturnPressed: {
                            if (root.notification && text.trim().length > 0) {
                                Notifications.replyToNotification(root.notification, text)
                                text = ""
                            }
                        }
                        Keys.onEnterPressed: {
                            if (root.notification && text.trim().length > 0) {
                                Notifications.replyToNotification(root.notification, text)
                                text = ""
                            }
                        }
                        Keys.onEscapePressed: {
                            focus = false
                        }
                    }
                }

                Rectangle {
                    implicitWidth: 32
                    implicitHeight: 32
                    radius: Theme.cornerFull
                    color: replyInput.text.trim().length > 0 ? Theme.primary : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "send"
                        color: replyInput.text.trim().length > 0 ? Theme.on_primary : Theme.outline
                        font.family: Theme.iconFontFamily
                        font.pixelSize: Theme.notifIconSize
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            mouse.accepted = true
                            if (root.notification && replyInput.text.trim().length > 0) {
                                Notifications.replyToNotification(root.notification, replyInput.text)
                                replyInput.text = ""
                            }
                        }
                    }
                }
            }
        }
    }
}
