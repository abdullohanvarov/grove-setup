import QtQuick
import org.kde.kirigami as K
Rectangle {   // tinted while on; the round part switches, the rest opens the list
    id: w
    property string glyph
    property string title
    property string note
    property bool on: false
    signal tapped()
    signal opened()
    radius: 20; color: on ? "#2eff9270" : "#392925"
    Behavior on color { ColorAnimation { duration: 140 } }
    Rectangle { anchors.fill: parent; radius: 20; color: "#f6efec"; opacity: body.containsMouse ? .06 : 0 }
    MouseArea { id: body; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.opened(); Accessible.role: Accessible.Button; Accessible.name: w.title + ", show list" }
    Rectangle {
        x: 11; anchors.verticalCenter: parent.verticalCenter; width: 42; height: 42; radius: 21
        color: w.on ? (sw.containsMouse ? "#ffb196" : "#ff9270") : sw.containsMouse ? "#61453e" : "#563d37"
        Behavior on color { ColorAnimation { duration: 140 } }
        activeFocusOnTab: true; border.width: activeFocus ? 2 : 0; border.color: "#f6efec"
        Keys.onSpacePressed: w.tapped()
        Accessible.role: Accessible.CheckBox; Accessible.name: w.title; Accessible.checked: w.on
        K.Icon { roundToIconSize: false; anchors.centerIn: parent; width: 21; height: 21; source: w.glyph; isMask: true; color: w.on ? "#2a120c" : "#f6efec" }
        MouseArea { id: sw; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.tapped() }
    }
    Txt { x: 63; y: parent.height / 2 - 19; height: 20; width: parent.width - 86; text: w.title; font.pixelSize: 14; font.weight: Font.DemiBold }
    Txt { x: 63; y: parent.height / 2 + 1; height: 18; width: parent.width - 86; text: w.note; font.pixelSize: 12; color: w.on ? "#d8c9c4" : "#b5a19b" }
    K.Icon { roundToIconSize: false; anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14; source: "go-next-symbolic"; isMask: true; color: "#b5a19b" }
}
