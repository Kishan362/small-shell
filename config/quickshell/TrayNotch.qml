import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray

PanelWindow {
    id: win

    property color accent: "#89b4fa"
    property color textPrimary: "#cdd6f4"
    property color textMuted: "#a6adc8"
    property color bgColor: "#1e1e2e"
    property color outlineColor: "#45475a"

    readonly property var items: SystemTray.items.values
    property bool shown: false

    onItemsChanged: {
        if (items.length > 0) {
            shown = true
            hideTimer.stop()
        } else if (shown) {
            hideTimer.restart()
        }
    }

    Timer {
        id: hideTimer
        interval: 180
        repeat: false
        onTriggered: win.shown = false
    }

    function resolveTrayIcon(icon) {
        if (!icon) return ""
        let s = String(icon)
        if (s.indexOf("?path=") !== -1) {
            let parts = s.split("?path=")
            if (parts.length === 2) return "file://" + decodeURIComponent(parts[1])
        }
        if (s.startsWith("/")) return "file://" + s
        if (s.startsWith("file://") || s.startsWith("image://") || s.startsWith("http")) return s
        return Quickshell.iconPath(s, true) || ""
    }

    visible: shown
    implicitWidth: Math.max(38, trayRow.implicitWidth + 12)
    implicitHeight: 34
    anchors { top: true; right: true }
    margins.top: 3
    margins.right: 8
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell-tray"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: Region {
        item: glassCard
        radius: glassCard.radius
    }

    Rectangle {
        id: glassCard
        anchors.fill: parent
        radius: height / 2
        color: Qt.rgba(win.bgColor.r, win.bgColor.g, win.bgColor.b, 0.72)
        border.width: 1
        border.color: Qt.rgba(win.accent.r, win.accent.g, win.accent.b, 0.2)
        opacity: win.items.length > 0 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
                GradientStop { position:0; color: Qt.rgba(1,1,1,0.14) }
                GradientStop { position:0.55; color: Qt.rgba(1,1,1,0.02) }
                GradientStop { position:1; color: Qt.rgba(0,0,0,0.08) }
            }
        }

        Row {
            id: trayRow
            anchors.centerIn: parent
            spacing: 2

            Repeater {
                model: win.items

                delegate: Item {
                    id: trayButton
                    required property var modelData
                    required property int index

                    width: 26
                    height: 26

                    Rectangle {
                        anchors.fill: parent
                        radius: 13
                        color: trayHover.hovered
                            ? Qt.rgba(win.accent.r, win.accent.g, win.accent.b, 0.16)
                            : "transparent"
                        Behavior on color { ColorAnimation { duration: 100 } }
                    }

                    Image {
                        id: trayIcon
                        anchors.centerIn: parent
                        width: 17
                        height: 17
                        source: win.resolveTrayIcon(trayButton.modelData.icon)
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        smooth: true
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: trayIcon.status !== Image.Ready
                        text: (trayButton.modelData.id || "?").charAt(0).toUpperCase()
                        color: win.textMuted
                        font.pixelSize: 9
                        font.bold: true
                    }

                    HoverHandler { id: trayHover }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        onClicked: (m) => {
                            if (m.button === Qt.MiddleButton) {
                                trayButton.modelData.secondaryActivate()
                                return
                            }
                            if (trayButton.modelData.hasMenu) trayMenu.open()
                            else trayButton.modelData.activate()
                        }
                    }

                    WheelHandler {
                        onWheel: (event) => {
                            let delta = event.angleDelta.y > 0 ? 120 : -120
                            trayButton.modelData.scroll(delta, false)
                            event.accepted = true
                        }
                    }

                    QsMenuAnchor {
                        id: trayMenu
                        menu: trayButton.modelData.menu
                        anchor.item: trayButton
                        anchor.edges: Edges.Bottom | Edges.Right
                    }
                }
            }
        }
    }
}
