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
    Rectangle { anchors.fill: parent; radius: height / 2; color: k.main ? (k.containsMouse ? "#c0ecb0" : "#a9dc9b") : k.containsMouse ? "#40a0aea6" : "transparent"; border.width: k.activeFocus ? 2 : 0; border.color: "#edf2ec" }
    K.Icon { roundToIconSize: false; anchors.centerIn: parent; width: k.main ? 20 : 16; height: width; source: k.glyph; isMask: true; color: k.main ? "#10201a" : k.on ? "#a9dc9b" : "#edf2ec" }
    Rectangle { visible: k.on; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 5; width: 4; height: 4; radius: 2; color: "#a9dc9b" }
}
