import QtQuick
import QtQuick.Controls as C
import org.kde.kirigami as K
Rectangle {
    id: b
    property string glyph: ""
    property string label: ""
    property string hint: ""
    property bool on: false
    property bool flat: false
    property int glyphSize: 18
    signal tapped()
    implicitWidth: label ? row.implicitWidth + 24 : 36
    implicitHeight: 36
    radius: height / 2
    opacity: enabled ? 1 : .35
    color: on ? (m.containsMouse ? "#fbcaa8" : "#f4b48c") : m.containsMouse ? "#323e6b" : flat ? "transparent" : "#283155"
    activeFocusOnTab: true
    border.width: activeFocus ? 2 : 0; border.color: "#c9cbdc"
    Keys.onReturnPressed: tapped()
    Keys.onSpacePressed: tapped()
    Accessible.role: Accessible.Button
    Accessible.name: hint || label
    Row {
        id: row
        anchors.centerIn: parent; spacing: 8
        K.Icon { roundToIconSize: false; visible: b.glyph.length > 0; width: b.glyphSize; height: b.glyphSize; anchors.verticalCenter: parent.verticalCenter; source: b.glyph; isMask: true; color: b.on ? "#1a1a30" : "#f1f0f5" }
        Txt { visible: b.label.length > 0; text: b.label; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 13; font.weight: Font.Medium; color: b.on ? "#1a1a30" : "#f1f0f5" }
    }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.tapped() }
    C.ToolTip.visible: m.containsMouse && hint.length > 0 && !label
    C.ToolTip.delay: 600
    C.ToolTip.text: hint
}
