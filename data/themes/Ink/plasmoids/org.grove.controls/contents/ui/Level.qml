import QtQuick
import org.kde.kirigami as K
Item {   // icon button, slim track, percentage
    id: s
    property real value: 0
    property bool dim: false
    property string glyph
    property string name
    signal moved(real v)
    signal iconTapped()
    height: 40
    readonly property real v: Math.max(0, Math.min(1, value))
    readonly property bool hot: m.containsMouse || m.pressed || activeFocus
    function put(x) { moved(Math.max(0, Math.min(1, (x - 9) / (track.width - 18)))) }
    activeFocusOnTab: true
    Keys.onLeftPressed: moved(Math.max(0, v - .05))
    Keys.onRightPressed: moved(Math.min(1, v + .05))
    Accessible.role: Accessible.Slider; Accessible.name: s.name
    Btn { y: 2; flat: true; glyphSize: 20; glyph: s.glyph; hint: s.name; onTapped: s.iconTapped() }
    Rectangle {
        id: track
        x: 46; width: s.width - 46 - 50; height: 10; radius: 5; anchors.verticalCenter: parent.verticalCenter; color: "#494745"
        Rectangle { width: knob.x + 9; height: 10; radius: 5; color: s.dim ? "#787672" : "#ead9b5" }
        Rectangle {
            id: knob
            x: (track.width - 18) * s.v; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; radius: 9
            color: s.dim ? "#a8a49d" : "#f1efeb"; border.width: 3; border.color: s.dim ? "#787672" : "#ead9b5"; scale: s.hot ? 1.2 : 1
            Behavior on scale { NumberAnimation { duration: 100 } }
        }
    }
    Txt { anchors.right: parent.right; anchors.rightMargin: 6; width: 42; height: parent.height; horizontalAlignment: Text.AlignRight; text: Math.round(s.v * 100) + "%"; font.pixelSize: 13; font.weight: Font.Medium; color: s.dim ? "#a8a49d" : "#f1efeb" }
    MouseArea {
        id: m
        x: 46; width: track.width; height: parent.height; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; preventStealing: true
        onPressed: e => s.put(e.x)
        onPositionChanged: e => { if (pressed) s.put(e.x) }
        onWheel: e => s.moved(Math.max(0, Math.min(1, s.v + (e.angleDelta.y > 0 ? .05 : -.05))))
    }
}
