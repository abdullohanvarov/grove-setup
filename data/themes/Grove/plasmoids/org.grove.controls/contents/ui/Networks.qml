import QtQuick
import QtQuick.Controls as C
import org.kde.kirigami as K
import org.kde.plasma.networkmanagement as Net
ListView {
    id: list
    property var handler
    clip: true; spacing: 4; boundsBehavior: Flickable.StopAtBounds
    Component.onCompleted: handler.requestScan()
    model: Net.AppletProxyModel { sourceModel: Net.NetworkModel {} }
    delegate: Rectangle {
        id: ap
        readonly property bool wifi: model.Type === Net.Enums.Wireless
        readonly property bool live: model.ConnectionState === Net.Enums.Activated
        readonly property bool busy: model.ConnectionState === Net.Enums.Activating
        readonly property bool locked: [Net.Enums.StaticWep, Net.Enums.WpaPsk, Net.Enums.Wpa2Psk, Net.Enums.SAE].includes(model.SecurityType)
        property bool ask: false
        width: list.width; visible: wifi; height: !wifi ? 0 : ask ? 100 : 52; radius: 18
        color: hit.containsMouse ? "#30403a" : live ? "#2d3b35" : "transparent"
        function join() {
            if (live) handler.deactivateConnection(model.ConnectionPath, model.DevicePath)
            else if (model.Uuid) handler.activateConnection(model.ConnectionPath, model.DevicePath, model.SpecificPath)
            else if (!locked) handler.addAndActivateConnection(model.DevicePath, model.SpecificPath)
            else if (!ask) { ask = true; pass.forceActiveFocus() }
            else if (pass.text) { handler.addAndActivateConnection(model.DevicePath, model.SpecificPath, pass.text); pass.clear(); ask = false }
        }
        MouseArea { id: hit; width: parent.width; height: 52; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: !ap.busy; onClicked: ap.join() }
        K.Icon { roundToIconSize: false; x: 12; y: 16; width: 20; height: 20; source: model.ConnectionIcon; isMask: true; color: ap.live ? "#edf2ec" : "#edf2ec" }
        Txt { x: 44; y: 8; height: 19; width: parent.width - 56; text: model.ItemUniqueName || model.Ssid || "Hidden network"; font.pixelSize: 13; font.weight: Font.Medium }
        Txt { x: 44; y: 26; height: 17; font.pixelSize: 12; color: "#a0aea6"; text: ap.live ? "Connected, click to disconnect" : ap.busy ? "Connecting" : model.Uuid ? "Saved" : ap.locked ? "Needs a password" : "Open network" }
        C.TextField { id: pass; visible: ap.ask; x: 12; y: 54; width: parent.width - 92; height: 36; echoMode: TextInput.Password; placeholderText: "Password"; onAccepted: ap.join() }
        Btn { visible: ap.ask; anchors.right: parent.right; anchors.rightMargin: 10; y: 54; label: "Join"; onTapped: ap.join() }
    }
}
