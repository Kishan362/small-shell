import QtQuick
import QtQuick.Layouts

Rectangle {
    id: osd

    property bool muted: false
    property bool isBrightness: false
    property real level: 0

    property color accentColor: "#89b4fa"
    property color warnColor: "#f9e2af"
    property color trackColor: "#313244"
    property color bgColor: "#1e1e2e"
    property color fgColor: "#cdd6f4"
    property color mutedColor: "#6c7086"

    implicitWidth: 230
    implicitHeight: 46
    radius: 15
    gradient: Gradient {
        GradientStop { position:0; color: Qt.rgba(Qt.lighter(osd.bgColor, 1.25).r, Qt.lighter(osd.bgColor, 1.25).g, Qt.lighter(osd.bgColor, 1.25).b, 0.9) }
        GradientStop { position:1; color: Qt.rgba(Qt.darker(osd.bgColor, 1.12).r, Qt.darker(osd.bgColor, 1.12).g, Qt.darker(osd.bgColor, 1.12).b, 0.86) }
    }
    border.width: 1
    border.color: Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.32)

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        gradient: Gradient {
            GradientStop { position:0; color: Qt.rgba(1,1,1,0.14) }
            GradientStop { position:0.5; color: Qt.rgba(1,1,1,0.02) }
            GradientStop { position:1; color: Qt.rgba(0,0,0,0.08) }
        }
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.max(1, parent.radius-1)
        color: "transparent"
        border.color: Qt.rgba(1,1,1,0.16)
        border.width: 1
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 14
        spacing: 10

        Rectangle {
            width: 26
            height: 26
            radius: 8
            color: Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.18)
            Text {
                anchors.centerIn: parent
                text: osd.muted ? "🔇" : osd.isBrightness ? "☀️" : "🔊"
                font.pixelSize: 12
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 6
            radius: 3
            color: osd.trackColor

            Rectangle {
                width: parent.width * (osd.muted ? 0 : Math.max(0, Math.min(1, osd.level)))
                height: parent.height
                radius: parent.radius
                color: osd.isBrightness ? osd.warnColor : osd.accentColor
                Behavior on width { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: 150 } }
            }
        }

        Text {
            Layout.preferredWidth: 34
            horizontalAlignment: Text.AlignRight
            text: osd.muted ? "muted" : Math.round(Math.max(0, Math.min(1, osd.level)) * 100) + "%"
            color: osd.muted ? osd.mutedColor : osd.fgColor
            font.pixelSize: 10
            font.bold: true
        }
    }
}
