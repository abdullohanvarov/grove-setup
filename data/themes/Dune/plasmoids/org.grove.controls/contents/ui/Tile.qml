import QtQuick
import org.kde.kirigami as K
Item {   // round switch with its name below
    id: t
    property string glyph
    property string title
    property string hint
    property bool on: false
    property color tint: "#f4b48c"
    signal tapped()
    width: 90; height: 80
    opacity: enabled ? 1 : .4
    activeFocusOnTab: true
    Keys.onSpacePressed: tapped()
    Keys.onReturnPressed: tapped()
    Accessible.role: Accessible.CheckBox; Accessible.name: hint || title; Accessible.checked: on
    Rectangle {
        id: disc
        anchors.horizontalCenter: parent.horizontalCenter; width: 54; height: 54; radius: 27
        color: t.on ? t.tint : m.containsMouse ? "#323e6b" : "#283155"
        border.width: t.activeFocus ? 2 : 0; border.color: "#f1f0f5"
        scale: m.pressed ? .94 : 1
        Behavior on scale { NumberAnimation { duration: 80 } }
        Behavior on color { ColorAnimation { duration: 140 } }
        K.Icon { roundToIconSize: false; anchors.centerIn: parent; width: 22; height: 22; source: t.glyph; isMask: true; color: t.on ? "#1a1a30" : "#f1f0f5" }
    }
    Txt { y: 60; width: parent.width; height: 18; horizontalAlignment: Text.AlignHCenter; text: t.title; font.pixelSize: 12; font.weight: t.on ? Font.DemiBold : Font.Normal; color: t.on ? "#f1f0f5" : "#c9cbdc" }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: t.tapped() }
}
