import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

ColumnLayout {
    id: root

    property color accent: "#89b4fa"
    property color textPrimary: "#cdd6f4"
    property color textMuted: "#a6adc8"
    property color trackColor: "#313244"
    property color outlineColor: "#45475a"
    property color bgColor: "#1e1e2e"

    Layout.fillWidth: true
    spacing: 9

    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool micMuted: {
        let s = source
        return s && s.audio ? s.audio.muted : false
    }
    readonly property real micVolume: {
        let s = source
        return s && s.audio ? s.audio.volume : 0
    }
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    readonly property var activeSink: Pipewire.defaultAudioSink

    PwObjectTracker {
        objects: Pipewire.nodes.values.filter(n => n.audio && !n.isStream)
    }

    function setMicVolume(v) {
        let s = source
        if (!s || !s.audio) return
        let c = Math.max(0, Math.min(1, v))
        s.audio.volume = c
        if (c > 0 && s.audio.muted) s.audio.muted = false
    }

    function toggleMicMute() {
        let s = source
        if (!s || !s.audio) return
        s.audio.muted = !s.audio.muted
    }

    function switchSink(node) {
        if (!node) return
        Pipewire.preferredDefaultAudioSink = node
        sinkProc.command = ["wpctl", "set-default", String(node.id)]
        sinkProc.running = true
    }

    function shortSinkName(node) {
        if (!node) return "Output"
        let d = node.description || node.nickname || node.name || "Output"
        if (d.indexOf("Speaker") !== -1) return "Speaker"
        if (d.toLowerCase().indexOf("headphone") !== -1) return "Headphones"
        if (d.toLowerCase().indexOf("headset") !== -1) return "Headset"
        let m = d.match(/HDMI \/ DisplayPort (\d+)/)
        if (m) return "HDMI " + m[1]
        let words = d.trim().split(/\s+/)
        return words[words.length - 1]
    }

    Process {
        id: sinkProc
        running: false
        environment: ({ PATH: "/run/wrappers/bin:/run/current-system/sw/bin:/usr/bin:/bin:" + (Quickshell.env("PATH") || "") })
        onExited: (_c, _s) => { sinkProc.running = false }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Rectangle {
            width: 24; height: 24; radius: 8
            color: micIconHover.hovered ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.16) : "transparent"
            Behavior on color { ColorAnimation { duration: 120 } }
            Text {
                anchors.centerIn: parent
                text: root.micMuted ? "🎙" : "🎤"
                font.pixelSize: 12
                opacity: root.micMuted ? 0.5 : 1.0
            }
            HoverHandler { id: micIconHover }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleMicMute() }
        }
        Rectangle {
            id: micTrack
            Layout.fillWidth: true
            implicitHeight: 8
            radius: 4
            color: root.bgColor
            border.width: 1
            border.color: Qt.rgba(root.outlineColor.r, root.outlineColor.g, root.outlineColor.b, 0.2)
            Rectangle {
                width: Math.max(0, micTrack.width * (root.micMuted ? 0 : root.micVolume))
                height: parent.height
                radius: parent.radius
                color: root.micMuted ? root.outlineColor : root.accent
                Behavior on width { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
            }
            Rectangle {
                visible: !root.micMuted
                width: 12; height: 12; radius: 6
                color: root.accent
                border.width: 2
                border.color: root.bgColor
                x: Math.max(-6, Math.min(micTrack.width - 6, micTrack.width * root.micVolume - 6))
                anchors.verticalCenter: parent.verticalCenter
                Behavior on x { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
            }
            MouseArea {
                anchors.fill: parent
                anchors.topMargin: -8
                anchors.bottomMargin: -8
                cursorShape: Qt.SizeHorCursor
                function apply(mx) {
                    root.setMicVolume(mx / micTrack.width)
                }
                onPressed: (m) => apply(m.x)
                onPositionChanged: (m) => { if (pressed) apply(m.x) }
            }
        }
        Text {
            Layout.preferredWidth: 34
            horizontalAlignment: Text.AlignRight
            text: root.micMuted ? "muted" : Math.round(root.micVolume * 100) + "%"
            color: root.micMuted ? root.textMuted : root.accent
            font.pixelSize: 9
            font.bold: true
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 6
        visible: root.sinks.length > 0
        Text { text: "Output"; color: root.textMuted; font.pixelSize: 8; font.bold: true }
        Repeater {
            model: root.sinks
            delegate: Rectangle {
                required property var modelData
                readonly property bool active: root.activeSink !== null && modelData.id === root.activeSink.id
                implicitHeight: 18
                implicitWidth: sinkLabel.implicitWidth + 14
                radius: 9
                color: active
                    ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.2)
                    : (sinkHover.hovered ? Qt.rgba(root.trackColor.r, root.trackColor.g, root.trackColor.b, 0.55) : Qt.rgba(root.trackColor.r, root.trackColor.g, root.trackColor.b, 0.28))
                border.width: 1
                border.color: active ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.45) : "transparent"
                Behavior on color { ColorAnimation { duration: 100 } }
                HoverHandler { id: sinkHover }
                Text {
                    id: sinkLabel
                    anchors.centerIn: parent
                    text: root.shortSinkName(modelData)
                    color: active ? root.accent : root.textMuted
                    font.pixelSize: 8
                    font.bold: active
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.switchSink(modelData)
                }
            }
        }
    }
}
