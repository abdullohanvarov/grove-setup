import QtQuick
import org.kde.kirigami as K
import org.kde.plasma.private.volume
ListView {
    id: list
    clip: true; spacing: 4; boundsBehavior: Flickable.StopAtBounds
    model: PulseObjectFilterModel { sourceModel: SinkModel {} }
    delegate: Rectangle {
        id: out
        required property var model
        readonly property var dev: model.PulseObject
        readonly property bool sel: !!dev && dev.default
        width: list.width; height: 48; radius: 18; color: hit.containsMouse ? "#30403a" : sel ? "#2d3b35" : "transparent"
        MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: out.dev.default = true }
        K.Icon { roundToIconSize: false; x: 12; y: 14; width: 20; height: 20; source: "audio-speakers-symbolic"; isMask: true; color: out.sel ? "#edf2ec" : "#edf2ec" }
        Txt { x: 44; height: parent.height; width: parent.width - 56; font.pixelSize: 13; font.weight: out.sel ? Font.DemiBold : Font.Normal; text: out.dev ? (out.dev.description || out.dev.name).replace(/^.*(?:Audio Controller|HD Audio|sof-hda-dsp|Generic)\s+(?=\S)/i, "") : "" }
    }
}
