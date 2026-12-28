import QtQuick
import org.kde.kirigami as K
MouseArea {
    id: k
    property string glyph
    property string name
    property bool on: false        // toggled
    property bool main: false      // filled
    property int size: 32
    width: size; height: size; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; opacity: enabled ? 1 : .35
    activeFocusOnTab: true; Keys.onReturnPressed: clicked(null); Keys.onSpacePressed: clicked(null)
    Accessible.role: Accessible.Button; Accessible.name: name
    Rectangle { anchors.fill: parent; radius: height / 2; color: k.main ? (k.containsMouse ? "#fbc3d8" : "#f5a3c3") : k.containsMouse ? "#40b09fb0" : "transparent"; border.width: k.activeFocus ? 2 : 0; border.color: "#f5eef4" }
    K.Icon { roundToIconSize: false; anchors.centerIn: parent; width: k.main ? 20 : 16; height: width; source: k.glyph; isMask: true; color: k.main ? "#2b1123" : k.on ? "#f5a3c3" : "#f5eef4" }
    Rectangle { visible: k.on; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 5; width: 4; height: 4; radius: 2; color: "#f5a3c3" }
}
