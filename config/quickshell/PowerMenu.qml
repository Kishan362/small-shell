import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: panel

    property color accent: "#89b4fa"
    property color textPrimary: "#cdd6f4"
    property color textMuted: "#a6adc8"
    property color surfaceColor: "#1e1e2e"
    property color trackColor: "#313244"
    property color outlineColor: "#45475a"
    property color dangerColor: "#f38ba8"

    property int cursor: 0
    property int confirmIndex: -1
    property var actions: [
        { key: "lock",     label: "Lock",     icon: "🔒", cmd: ["bash", (Quickshell.env("HOME") || "") + "/.config/quickshell/lock.sh"], dangerous: false },
        { key: "suspend",  label: "Suspend",  icon: "☾",  cmd: ["systemctl", "suspend"], dangerous: false },
        { key: "logout",   label: "Logout",   icon: "⎋",  cmd: ["bash", "-c", "loginctl terminate-user \"$USER\""], dangerous: true },
        { key: "reboot",   label: "Reboot",   icon: "↻",  cmd: ["systemctl", "reboot"], dangerous: true },
        { key: "shutdown", label: "Shutdown", icon: "⏻",  cmd: ["systemctl", "poweroff"], dangerous: true }
    ]

    signal closeRequested()

    function open() {
        cursor = 0
        confirmIndex = -1
        confirmTimer.stop()
    }

    function move(dir) {
        cursor = (cursor + dir + actions.length) % actions.length
        confirmIndex = -1
        confirmTimer.stop()
    }

    function activate(i) {
        if (i < 0 || i >= actions.length) return
        cursor = i
        let a = actions[i]
        if (a.dangerous && confirmIndex !== i) {
            confirmIndex = i
            confirmTimer.restart()
            return
        }
        confirmIndex = -1
        confirmTimer.stop()
        actionProc.command = a.cmd
        actionProc.running = true
        closeRequested()
    }

    function handleKey(e) {
        if (e.key === Qt.Key_Left || e.key === Qt.Key_Up || e.key === Qt.Key_H) {
            move(-1); e.accepted = true
        } else if (e.key === Qt.Key_Right || e.key === Qt.Key_Down || e.key === Qt.Key_L) {
            move(1); e.accepted = true
        } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) {
            activate(cursor); e.accepted = true
        } else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_5) {
            activate(e.key - Qt.Key_1); e.accepted = true
        } else if (e.key === Qt.Key_Escape) {
            closeRequested(); e.accepted = true
        }
    }

    Timer {
        id: confirmTimer
        interval: 3000
        repeat: false
        onTriggered: panel.confirmIndex = -1
    }

    Process {
        id: actionProc
        running: false
        environment: ({ PATH: "/run/wrappers/bin:/run/current-system/sw/bin:/usr/bin:/bin:" + (Quickshell.env("PATH") || "") })
        onExited: (_c, _s) => { actionProc.running = false }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Text { text: "Power"; color: panel.textPrimary; font.pixelSize: 13; font.bold: true }
            Item { Layout.fillWidth: true }
            Rectangle {
                width: 22; height: 22; radius: 11
                color: closeHover.hovered ? Qt.rgba(panel.accent.r, panel.accent.g, panel.accent.b, 0.16) : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }
                Text { anchors.centerIn: parent; text: "✕"; color: closeHover.hovered ? panel.accent : panel.textMuted; font.pixelSize: 11; font.bold: true }
                HoverHandler { id: closeHover }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: panel.closeRequested() }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 8

            Repeater {
                model: panel.actions

                delegate: Rectangle {
                    required property var modelData
                    required property int index

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 12
                    property bool isCursor: panel.cursor === index
                    property bool isConfirm: panel.confirmIndex === index
                    property color danger: panel.dangerColor
                    color: isConfirm
                        ? Qt.rgba(danger.r, danger.g, danger.b, 0.22)
                        : isCursor
                            ? Qt.rgba(panel.accent.r, panel.accent.g, panel.accent.b, 0.18)
                            : (btnHover.hovered ? Qt.rgba(panel.trackColor.r, panel.trackColor.g, panel.trackColor.b, 0.55) : Qt.rgba(panel.trackColor.r, panel.trackColor.g, panel.trackColor.b, 0.28))
                    border.width: isCursor || isConfirm ? 2 : 1
                    border.color: isConfirm
                        ? danger
                        : isCursor
                            ? panel.accent
                            : Qt.rgba(panel.outlineColor.r, panel.outlineColor.g, panel.outlineColor.b, 0.2)
                    Behavior on color { ColorAnimation { duration: 120 } }

                    HoverHandler { id: btnHover }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 4
                        Text {
                            Layout.fillWidth: true
                            text: modelData.icon
                            color: isConfirm ? danger : (isCursor ? panel.accent : panel.textPrimary)
                            font.pixelSize: 22
                            horizontalAlignment: Text.AlignHCenter
                        }
                        Text {
                            Layout.fillWidth: true
                            text: isConfirm ? "Confirm?" : modelData.label
                            color: isConfirm ? danger : (isCursor ? panel.accent : panel.textMuted)
                            font.pixelSize: 9
                            font.bold: true
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            panel.cursor = index
                            panel.activate(index)
                        }
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: "← → select · Enter run · 1-5 quick · Esc close"
            color: panel.textMuted
            font.pixelSize: 8
            horizontalAlignment: Text.AlignHCenter
        }
    }
}
