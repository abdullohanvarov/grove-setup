import QtQuick
import org.kde.kirigami as K
import org.kde.bluezqt as Bluez
ListView {
    id: list
    clip: true; spacing: 4; boundsBehavior: Flickable.StopAtBounds
    property var scanning: null
    function stop() { if (scanning) scanning.stopDiscovery(); scanning = null }
    function scan() { scanning = Bluez.Manager.usableAdapter; if (scanning) { scanning.startDiscovery(); limit.restart() } }
    Timer { id: limit; interval: 15000; onTriggered: list.stop() }
    Component.onDestruction: stop()
    model: Bluez.Manager.bluetoothOperational ? Bluez.Manager.devices : []
    header: Item { width: list.width; height: 44; Btn { label: list.scanning ? "Looking for devices" : "Find new devices"; enabled: Bluez.Manager.bluetoothOperational && !list.scanning; onTapped: list.scan() } }
    delegate: Rectangle {
        id: dev
        required property var modelData
        width: list.width; height: 52; radius: 18; color: hit.containsMouse ? "#4d344d" : modelData.connected ? "#483048" : "transparent"
        MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { const d = dev.modelData; if (d.connected) d.disconnectFromDevice(); else if (d.paired) d.connectToDevice(); else d.pair() } }
        K.Icon { roundToIconSize: false; x: 12; y: 16; width: 20; height: 20; source: "network-bluetooth-symbolic"; isMask: true; color: dev.modelData.connected ? "#f5eef4" : "#f5eef4" }
        Txt { x: 44; y: 8; height: 19; width: parent.width - 56; text: dev.modelData.name; font.pixelSize: 13; font.weight: Font.Medium }
        Txt { x: 44; y: 26; height: 17; font.pixelSize: 12; color: "#b09fb0"; text: dev.modelData.connected ? "Connected, click to disconnect" : dev.modelData.paired ? "Paired" : "Click to pair" }
    }
}
