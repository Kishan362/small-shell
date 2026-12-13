import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import Quickshell.Bluetooth

ColumnLayout {
    id: root

    property color accent: "#89b4fa"
    property color textPrimary: "#cdd6f4"
    property color textMuted: "#a6adc8"
    property color trackColor: "#313244"
    property color outlineColor: "#45475a"
    property color bgColor: "#1e1e2e"
    property color dangerColor: "#f38ba8"
    property color successColor: "#a6e3a1"

    property string expanded: ""
    property bool active: true
    property var pendingNetwork: null
    property string wifiPsk: ""

    readonly property var wifiDevice: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null
    readonly property var btAdapter: Bluetooth.defaultAdapter
    readonly property var networks: {
        if (!wifiDevice) return []
        return wifiDevice.networks.values.slice().sort((a, b) =>
            (b.connected ? 1 : 0) - (a.connected ? 1 : 0) ||
            (b.known ? 1 : 0) - (a.known ? 1 : 0) ||
            (b.signalStrength || 0) - (a.signalStrength || 0))
    }
    readonly property var btDevices: {
        if (!btAdapter) return []
        return btAdapter.devices.values
            .filter(d => d.name !== "" && !d.blocked)
            .slice()
            .sort((a, b) =>
                (b.connected ? 1 : 0) - (a.connected ? 1 : 0) ||
                ((b.paired || b.bonded) ? 1 : 0) - ((a.paired || a.bonded) ? 1 : 0) ||
                (a.name || "").localeCompare(b.name || ""))
    }

    Layout.fillWidth: true
    spacing: 8

    onActiveChanged: {
        if (!active) {
            if (wifiDevice) wifiDevice.scannerEnabled = false
            if (btAdapter) btAdapter.discovering = false
            cancelPsk()
        } else {
            if (expanded === "wifi" && wifiDevice) wifiDevice.scannerEnabled = true
            if (expanded === "bt" && btAdapter && btAdapter.enabled) btAdapter.discovering = true
        }
    }

    function closeExpanded() {
        if (expanded === "wifi" && wifiDevice) wifiDevice.scannerEnabled = false
        if (expanded === "bt" && btAdapter) btAdapter.discovering = false
        expanded = ""
        cancelPsk()
    }

    function openSection(id) {
        if (expanded === id) return
        if (expanded === "wifi" && wifiDevice) wifiDevice.scannerEnabled = false
        if (expanded === "bt" && btAdapter) btAdapter.discovering = false
        cancelPsk()
        expanded = id
        if (id === "wifi" && wifiDevice) wifiDevice.scannerEnabled = true
        if (id === "bt" && btAdapter && btAdapter.enabled) btAdapter.discovering = true
    }

    function toggleExpander(id) {
        if (expanded === id) closeExpanded()
        else openSection(id)
    }

    function cancelPsk() {
        pendingNetwork = null
        pskInput.text = ""
        wifiPsk = ""
    }

    function chooseNetwork(n) {
        if (!n) return
        if (n.connected) {
            n.disconnect()
            return
        }
        if (n.security === WifiSecurityType.Open) {
            n.connect()
            return
        }
        pendingNetwork = n
        wifiPsk = ""
        Qt.callLater(() => pskInput.forceActiveFocus())
    }

    function submitPsk() {
        if (!pendingNetwork) return
        pendingNetwork.connectWithPsk(pskInput.text)
        cancelPsk()
    }

    function forgetNetwork(n) {
        if (!n || !n.known) return
        n.forget()
    }

    function chooseBtDevice(d) {
        if (!d) return
        if (d.connected) d.disconnect()
        else if (d.pairing) d.cancelPair()
        else if (d.paired || d.bonded) d.connect()
        else d.pair()
    }

    function wifiGlyph(strength) {
        let s = strength || 0
        if (s > 0.75) return "󰤨"
        if (s > 0.5) return "󰤥"
        if (s > 0.25) return "󰤢"
        return "󰤟"
    }

    function btGlyph(icon) {
        let i = (icon || "").toLowerCase()
        if (i.indexOf("headphone") !== -1 || i.indexOf("headset") !== -1 || i.indexOf("audio") !== -1) return "󰋋"
        if (i.indexOf("mouse") !== -1) return "󰍽"
        if (i.indexOf("keyboard") !== -1) return "󰌌"
        if (i.indexOf("phone") !== -1) return "󰏲"
        if (i.indexOf("speaker") !== -1) return "󰓃"
        if (i.indexOf("watch") !== -1) return "󰖉"
        if (i.indexOf("gamepad") !== -1 || i.indexOf("joystick") !== -1) return "󰖺"
        return "󰂯"
    }

    Timer {
        id: rescanTimer
        interval: 250
        repeat: false
        onTriggered: { if (root.wifiDevice) root.wifiDevice.scannerEnabled = true }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 28
            radius: 10
            color: root.expanded === "wifi"
                ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.16)
                : (wifiExpHover.hovered ? Qt.rgba(root.trackColor.r, root.trackColor.g, root.trackColor.b, 0.55) : Qt.rgba(root.trackColor.r, root.trackColor.g, root.trackColor.b, 0.28))
            border.width: 1
            border.color: root.expanded === "wifi" ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.4) : "transparent"
            Behavior on color { ColorAnimation { duration: 120 } }
            HoverHandler { id: wifiExpHover }
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 9
                anchors.rightMargin: 9
                spacing: 6
                Text { text: Networking.wifiEnabled ? "󰤨" : "󰤭"; color: Networking.wifiEnabled ? root.successColor : root.textMuted; font.pixelSize: 11 }
                Text { Layout.fillWidth: true; text: "Wi-Fi"; color: root.textPrimary; font.pixelSize: 9; font.bold: true; elide: Text.ElideRight }
                Text { text: root.expanded === "wifi" ? "▴" : "▾"; color: root.textMuted; font.pixelSize: 8 }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleExpander("wifi") }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 28
            radius: 10
            color: root.expanded === "bt"
                ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.16)
                : (btExpHover.hovered ? Qt.rgba(root.trackColor.r, root.trackColor.g, root.trackColor.b, 0.55) : Qt.rgba(root.trackColor.r, root.trackColor.g, root.trackColor.b, 0.28))
            border.width: 1
            border.color: root.expanded === "bt" ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.4) : "transparent"
            Behavior on color { ColorAnimation { duration: 120 } }
            HoverHandler { id: btExpHover }
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 9
                anchors.rightMargin: 9
                spacing: 6
                Text { text: (root.btAdapter && root.btAdapter.enabled) ? "󰂯" : "󰂲"; color: (root.btAdapter && root.btAdapter.enabled) ? root.accent : root.textMuted; font.pixelSize: 11 }
                Text { Layout.fillWidth: true; text: "Bluetooth"; color: root.textPrimary; font.pixelSize: 9; font.bold: true; elide: Text.ElideRight }
                Text { text: root.expanded === "bt" ? "▴" : "▾"; color: root.textMuted; font.pixelSize: 8 }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleExpander("bt") }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 6
        visible: root.expanded === "wifi"
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Text { Layout.fillWidth: true; text: root.networks.length > 0 ? root.networks.length + " networks" : "No networks found"; color: root.textMuted; font.pixelSize: 8 }
            Rectangle {
                visible: !!root.wifiDevice
                implicitHeight: 18
                implicitWidth: rescanLabel.implicitWidth + 14
                radius: 9
                color: rescanHover.hovered ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.2) : Qt.rgba(root.trackColor.r, root.trackColor.g, root.trackColor.b, 0.3)
                Behavior on color { ColorAnimation { duration: 100 } }
                Text { id: rescanLabel; anchors.centerIn: parent; text: "Scan"; color: root.accent; font.pixelSize: 8; font.bold: true }
                HoverHandler { id: rescanHover }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.wifiDevice) root.wifiDevice.scannerEnabled = false
                        rescanTimer.restart()
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 30
            radius: 9
            visible: !Networking.wifiEnabled
            color: Qt.rgba(root.trackColor.r, root.trackColor.g, root.trackColor.b, 0.25)
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 9
                anchors.rightMargin: 9
                spacing: 6
                Text { Layout.fillWidth: true; text: "Wi-Fi is off"; color: root.textMuted; font.pixelSize: 9 }
                Rectangle {
                    implicitHeight: 18
                    implicitWidth: turnOnWifi.implicitWidth + 14
                    radius: 9
                    color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.16)
                    Text { id: turnOnWifi; anchors.centerIn: parent; text: "Turn on"; color: root.accent; font.pixelSize: 8; font.bold: true }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Networking.wifiEnabled = true }
                }
            }
        }

        Repeater {
            model: root.networks.slice(0, 6)
            delegate: Rectangle {
                id: wifiRow
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 30
                radius: 9
                color: modelData.connected
                    ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.14)
                    : (wifiRowHover.hovered ? Qt.rgba(root.trackColor.r, root.trackColor.g, root.trackColor.b, 0.55) : Qt.rgba(root.trackColor.r, root.trackColor.g, root.trackColor.b, 0.25))
                border.width: 1
                border.color: modelData.connected ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.35) : "transparent"
                Behavior on color { ColorAnimation { duration: 100 } }
                HoverHandler { id: wifiRowHover }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 6
                    Text {
                        text: root.wifiGlyph(modelData.signalStrength)
                        color: modelData.connected ? root.accent : (modelData.known ? root.textPrimary : root.textMuted)
                        font.pixelSize: 11
                        Layout.preferredWidth: 14
                    }
                    Text {
                        Layout.fillWidth: true
                        text: modelData.name || "Hidden network"
                        color: modelData.connected ? root.textPrimary : root.textMuted
                        font.pixelSize: 9
                        font.bold: modelData.connected
                        elide: Text.ElideRight
                    }
                    Text {
                        visible: modelData.security !== WifiSecurityType.Open
                        text: "󰌾"
                        color: root.textMuted
                        font.pixelSize: 8
                    }
                    Text {
                        text: modelData.stateChanging ? "…" : modelData.connected ? "Connected" : modelData.known ? "Saved" : ""
                        color: modelData.connected ? root.accent : root.textMuted
                        font.pixelSize: 8
                        font.bold: modelData.connected
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (m) => {
                        if (m.button === Qt.RightButton) root.forgetNetwork(wifiRow.modelData)
                        else root.chooseNetwork(wifiRow.modelData)
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 32
            radius: 9
            visible: root.pendingNetwork !== null
            opacity: visible ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            color: Qt.rgba(root.bgColor.r, root.bgColor.g, root.bgColor.b, 0.75)
            border.width: 1
            border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.4)
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                spacing: 6
                Text { text: "🔑"; font.pixelSize: 9 }
                TextInput {
                    id: pskInput
                    Layout.fillWidth: true
                    color: root.textPrimary
                    font.pixelSize: 9
                    echoMode: TextInput.Password
                    selectByMouse: true
                    selectionColor: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.35)
                    selectedTextColor: root.textPrimary
                    focus: root.pendingNetwork !== null
                    onTextChanged: root.wifiPsk = pskInput.text
                    onAccepted: root.submitPsk()
                    Keys.onEscapePressed: root.cancelPsk()
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: pskInput.text === ""
                        text: "Password for " + (root.pendingNetwork ? root.pendingNetwork.name : "")
                        color: root.textMuted
                        font.pixelSize: 8
                        elide: Text.ElideRight
                    }
                }
                Rectangle {
                    implicitHeight: 18
                    implicitWidth: pskConnect.implicitWidth + 14
                    radius: 9
                    color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.18)
                    Text { id: pskConnect; anchors.centerIn: parent; text: "Connect"; color: root.accent; font.pixelSize: 8; font.bold: true }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.submitPsk() }
                }
                Text {
                    text: "✕"
                    color: root.textMuted
                    font.pixelSize: 9
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.cancelPsk() }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: "Click to connect · Right-click saved to forget"
            color: root.textMuted
            font.pixelSize: 7
            horizontalAlignment: Text.AlignHCenter
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 6
        visible: root.expanded === "bt"
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Text {
                Layout.fillWidth: true
                text: !root.btAdapter ? "No adapter" : !root.btAdapter.enabled ? "Bluetooth is off" : root.btAdapter.discovering ? "Scanning…" : root.btDevices.length + " devices"
                color: root.textMuted
                font.pixelSize: 8
            }
            Rectangle {
                visible: !!root.btAdapter && root.btAdapter.enabled
                implicitHeight: 18
                implicitWidth: btScanLabel.implicitWidth + 14
                radius: 9
                color: root.btAdapter && root.btAdapter.discovering
                    ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.2)
                    : (btScanHover.hovered ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.14) : Qt.rgba(root.trackColor.r, root.trackColor.g, root.trackColor.b, 0.3))
                Behavior on color { ColorAnimation { duration: 100 } }
                Text { id: btScanLabel; anchors.centerIn: parent; text: root.btAdapter && root.btAdapter.discovering ? "Stop" : "Scan"; color: root.accent; font.pixelSize: 8; font.bold: true }
                HoverHandler { id: btScanHover }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { if (root.btAdapter) root.btAdapter.discovering = !root.btAdapter.discovering }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 30
            radius: 9
            visible: !root.btAdapter || !root.btAdapter.enabled
            color: Qt.rgba(root.trackColor.r, root.trackColor.g, root.trackColor.b, 0.25)
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 9
                anchors.rightMargin: 9
                spacing: 6
                Text { Layout.fillWidth: true; text: root.btAdapter ? "Bluetooth is off" : "No Bluetooth adapter"; color: root.textMuted; font.pixelSize: 9 }
                Rectangle {
                    visible: !!root.btAdapter
                    implicitHeight: 18
                    implicitWidth: turnOnBt.implicitWidth + 14
                    radius: 9
                    color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.16)
                    Text { id: turnOnBt; anchors.centerIn: parent; text: "Turn on"; color: root.accent; font.pixelSize: 8; font.bold: true }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (root.btAdapter) root.btAdapter.enabled = true } }
                }
            }
        }

        Repeater {
            model: root.btDevices.slice(0, 6)
            delegate: Rectangle {
                id: btRow
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 30
                radius: 9
                color: modelData.connected
                    ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.14)
                    : (btRowHover.hovered ? Qt.rgba(root.trackColor.r, root.trackColor.g, root.trackColor.b, 0.55) : Qt.rgba(root.trackColor.r, root.trackColor.g, root.trackColor.b, 0.25))
                border.width: 1
                border.color: modelData.connected ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.35) : "transparent"
                Behavior on color { ColorAnimation { duration: 100 } }
                HoverHandler { id: btRowHover }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 6
                    Text {
                        text: root.btGlyph(modelData.icon)
                        color: modelData.connected ? root.accent : (modelData.paired || modelData.bonded ? root.textPrimary : root.textMuted)
                        font.pixelSize: 11
                        Layout.preferredWidth: 14
                    }
                    Text {
                        Layout.fillWidth: true
                        text: modelData.name
                        color: modelData.connected ? root.textPrimary : root.textMuted
                        font.pixelSize: 9
                        font.bold: modelData.connected
                        elide: Text.ElideRight
                    }
                    Text {
                        text: modelData.connected
                            ? (modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%" : "Connected")
                            : modelData.pairing ? "Pairing…" : (modelData.paired || modelData.bonded) ? "Paired" : "Available"
                        color: modelData.connected ? root.accent : root.textMuted
                        font.pixelSize: 8
                        font.bold: modelData.connected
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (m) => {
                        if (m.button === Qt.RightButton) {
                            if (btRow.modelData.paired || btRow.modelData.bonded) btRow.modelData.forget()
                        } else {
                            root.chooseBtDevice(btRow.modelData)
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 30
            radius: 9
            visible: root.btAdapter && root.btAdapter.enabled && root.btDevices.length === 0
            color: Qt.rgba(root.trackColor.r, root.trackColor.g, root.trackColor.b, 0.22)
            Text { anchors.centerIn: parent; text: root.btAdapter && root.btAdapter.discovering ? "Searching for devices…" : "No devices in range"; color: root.textMuted; font.pixelSize: 8 }
        }

        Text {
            Layout.fillWidth: true
            text: "Click to connect/pair · Right-click paired to forget"
            color: root.textMuted
            font.pixelSize: 7
            horizontalAlignment: Text.AlignHCenter
        }
    }
}
