import QtQuick
Item {
    id: b
    property string icon
    property string label
    signal tapped()
    width: 84; height: 76; activeFocusOnTab: true
    Keys.onReturnPressed: tapped(); Keys.onSpacePressed: tapped()
    Accessible.role: Accessible.Button; Accessible.name: label
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter; width: 48; height: 48; radius: 24
        color: m.containsMouse ? "#4a5790" : "#b3212947"; border.width: b.activeFocus ? 2 : 0; border.color: "#f4b48c"
        Behavior on color { ColorAnimation { duration: 120 } }
        Image { anchors.centerIn: parent; width: 22; height: 22; sourceSize: Qt.size(44, 44); source: b.icon }
    }
    Text { y: 55; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: b.label; color: "#c9cbdc"; font.family: "Noto Sans"; font.pixelSize: 13 }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.tapped() }
}
