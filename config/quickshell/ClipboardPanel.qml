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
    property var entries: []
    property int cursor: 0
    property bool loading: false

    signal closeRequested()

    function shq(s) {
        return "'" + String(s).replace(/'/g, "'\\''") + "'"
    }

    function open() {
        cursor = 0
        entries = []
        loading = true
        listProc.running = true
    }

    function move(dir) {
        if (entries.length === 0) return
        cursor = (cursor + dir + entries.length) % entries.length
        list.positionViewAtIndex(cursor, ListView.Contain)
    }

    function copyCurrent() {
        let e = entries[cursor]
        if (!e || !/^\d+$/.test(e.id)) return
        copyProc.command = ["bash", "-c", "cliphist decode " + e.id + " | wl-copy"]
        copyProc.running = true
        closeRequested()
    }

    function deleteCurrent() {
        let e = entries[cursor]
        if (!e) return
        if (/^\d+$/.test(e.id)) {
            delProc.command = ["bash", "-c", "printf '%s\\n' " + shq(e.raw) + " | cliphist delete"]
            delProc.running = true
        }
        let a = entries.slice()
        a.splice(cursor, 1)
        entries = a
        if (cursor >= a.length) cursor = Math.max(0, a.length - 1)
    }

    function handleKey(e) {
        if (e.key === Qt.Key_Up || e.key === Qt.Key_K) {
            move(-1); e.accepted = true
        } else if (e.key === Qt.Key_Down || e.key === Qt.Key_J) {
            move(1); e.accepted = true
        } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
            copyCurrent(); e.accepted = true
        } else if (e.key === Qt.Key_Delete) {
            deleteCurrent(); e.accepted = true
        } else if (e.key === Qt.Key_Escape) {
            closeRequested(); e.accepted = true
        }
    }

    Process {
        id: listProc
        running: false
        environment: ({ PATH: "/run/wrappers/bin:/run/current-system/sw/bin:/usr/bin:/bin:" + (Quickshell.env("PATH") || "") })
        command: ["bash", "-c", "cliphist list | head -100"]
        stdout: SplitParser {
            onRead: (line) => {
                if (line === "") return
                let tab = line.indexOf("\t")
                let id = tab > 0 ? line.slice(0, tab).trim() : ""
                let preview = tab > 0 ? line.slice(tab + 1) : line
                let isImage = preview.indexOf("[[ binary data") !== -1
                let a = panel.entries.slice()
                a.push({ id: id, raw: line, preview: preview, isImage: isImage })
                panel.entries = a
            }
        }
        onExited: (_c, _s) => { panel.loading = false }
    }

    Process {
        id: copyProc
        running: false
        environment: ({ PATH: "/run/wrappers/bin:/run/current-system/sw/bin:/usr/bin:/bin:" + (Quickshell.env("PATH") || "") })
        onExited: (_c, _s) => { copyProc.running = false }
    }

    Process {
        id: delProc
        running: false
        environment: ({ PATH: "/run/wrappers/bin:/run/current-system/sw/bin:/usr/bin:/bin:" + (Quickshell.env("PATH") || "") })
        onExited: (_c, _s) => { delProc.running = false }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Text { text: "Clipboard"; color: panel.textPrimary; font.pixelSize: 13; font.bold: true }
            Rectangle {
                visible: panel.entries.length > 0
                implicitWidth: countLabel.implicitWidth + 12
                implicitHeight: 16
                radius: 8
                color: Qt.rgba(panel.accent.r, panel.accent.g, panel.accent.b, 0.15)
                Text { id: countLabel; anchors.centerIn: parent; text: panel.entries.length; color: panel.accent; font.pixelSize: 8; font.bold: true }
            }
            Item { Layout.fillWidth: true }
            Rectangle {
                implicitWidth: clearLabel.implicitWidth + 14
                implicitHeight: 20
                radius: 10
                color: clearHover.hovered ? Qt.rgba(panel.accent.r, panel.accent.g, panel.accent.b, 0.22) : Qt.rgba(panel.accent.r, panel.accent.g, panel.accent.b, 0.1)
                Behavior on color { ColorAnimation { duration: 120 } }
                Text { id: clearLabel; anchors.centerIn: parent; text: "Wipe"; color: panel.accent; font.pixelSize: 8; font.bold: true }
                HoverHandler { id: clearHover }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        wipeProc.running = true
                        panel.entries = []
                        panel.cursor = 0
                    }
                }
            }
            Rectangle {
                width: 22; height: 22; radius: 11
                color: closeHover.hovered ? Qt.rgba(panel.accent.r, panel.accent.g, panel.accent.b, 0.16) : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }
                Text { anchors.centerIn: parent; text: "✕"; color: closeHover.hovered ? panel.accent : panel.textMuted; font.pixelSize: 11; font.bold: true }
                HoverHandler { id: closeHover }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: panel.closeRequested() }
            }
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            model: panel.entries

            delegate: Rectangle {
                required property var modelData
                required property int index

                width: ListView.view.width
                height: 44
                radius: 10
                color: index === panel.cursor
                    ? Qt.rgba(panel.accent.r, panel.accent.g, panel.accent.b, 0.18)
                    : (entryHover.hovered ? Qt.rgba(panel.trackColor.r, panel.trackColor.g, panel.trackColor.b, 0.55) : Qt.rgba(panel.trackColor.r, panel.trackColor.g, panel.trackColor.b, 0.28))
                border.width: 1
                border.color: index === panel.cursor
                    ? panel.accent
                    : Qt.rgba(panel.outlineColor.r, panel.outlineColor.g, panel.outlineColor.b, 0.18)
                Behavior on color { ColorAnimation { duration: 100 } }

                HoverHandler { id: entryHover }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 9
                    anchors.rightMargin: 9
                    spacing: 8
                    Rectangle {
                        width: 24; height: 24; radius: 7
                        color: Qt.rgba(panel.accent.r, panel.accent.g, panel.accent.b, 0.14)
                        Text {
                            anchors.centerIn: parent
                            text: modelData.isImage ? "🖼" : "📄"
                            font.pixelSize: 10
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: modelData.isImage ? modelData.preview.replace(/\[\[ binary data /, "").replace(/ \]\]$/, "") : modelData.preview
                        color: panel.textPrimary
                        font.pixelSize: 9
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        textFormat: Text.PlainText
                    }
                    Text {
                        visible: index === panel.cursor
                        text: "⏎"
                        color: panel.accent
                        font.pixelSize: 10
                        font.bold: true
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        panel.cursor = index
                        panel.copyCurrent()
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: panel.entries.length === 0
                text: panel.loading ? "Loading…" : "Clipboard empty"
                color: panel.textMuted
                font.pixelSize: 10
            }
        }

        Text {
            Layout.fillWidth: true
            text: "↑ ↓ select · Enter copy · Del delete · Esc close"
            color: panel.textMuted
            font.pixelSize: 8
            horizontalAlignment: Text.AlignHCenter
        }
    }

    Process {
        id: wipeProc
        running: false
        environment: ({ PATH: "/run/wrappers/bin:/run/current-system/sw/bin:/usr/bin:/bin:" + (Quickshell.env("PATH") || "") })
        command: ["bash", "-c", "cliphist wipe"]
        onExited: (_c, _s) => { wipeProc.running = false }
    }
}
