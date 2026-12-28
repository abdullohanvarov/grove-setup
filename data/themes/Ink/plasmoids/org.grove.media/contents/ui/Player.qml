import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as K
import org.kde.plasma.private.mpris as Mpris
Item {
    id: v
    Float {}
    required property var app
    readonly property var p: app.player
    readonly property real length: p?.length ?? 0
    property real held: -1          // while dragging
    readonly property real at: held >= 0 ? held : Math.min(length, p?.position ?? 0)
    Layout.minimumWidth: 336; Layout.preferredWidth: 336; Layout.maximumWidth: 336
    Layout.minimumHeight: col.implicitHeight + 16; Layout.preferredHeight: col.implicitHeight + 16; Layout.maximumHeight: col.implicitHeight + 16
    function time(us) { const s = Math.max(0, Math.floor(us / 1e6)), h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60; return (h ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(s % 60).padStart(2, "0") }
    function jump(sec) { p.position = Math.max(0, Math.min(length, (p.position ?? 0) + sec * 1e6)); p.updatePosition() }
    Timer { running: v.app.expanded && v.app.playing; repeat: true; triggeredOnStart: true; interval: 1000; onTriggered: v.p?.updatePosition() }
    Column {
        id: col
        x: 8; y: 8; width: 320; spacing: 10
        Item {
            width: parent.width; height: 76
            Cover { width: 76; height: 76; art: v.app.expanded ? v.p?.artUrl ?? "" : ""; icon: v.p?.iconName ?? "" }
            Txt { x: 90; y: 6; width: 196; height: 22; text: v.p?.track || v.p?.identity || ""; font.pixelSize: 15; font.weight: Font.DemiBold }
            Txt { x: 90; y: 28; width: 196; height: 20; text: v.p?.artist || v.p?.album || ""; font.pixelSize: 13; color: "#cdcac4" }
            Txt { x: 90; y: 50; width: 196; height: 18; text: v.p?.identity ?? ""; font.pixelSize: 12; color: "#a8a49d" }
            Key { anchors.right: parent.right; y: 2; visible: !!v.p?.canRaise; glyph: "grove-open-symbolic"; name: "Open player"; onClicked: { v.app.expanded = false; v.p.Raise() } }
        }
        Item {   // position
            width: parent.width; height: 32; visible: v.length > 0
            Rectangle { y: 6; width: parent.width; height: 6; radius: 3; color: "#41403e" }
            Rectangle { y: 6; width: parent.width * Math.min(1, v.at / Math.max(1, v.length)); height: 6; radius: 3; color: "#ead9b5" }
            Rectangle { visible: seek.enabled && (seek.containsMouse || seek.pressed); x: parent.width * v.at / Math.max(1, v.length) - 7; y: 2; width: 14; height: 14; radius: 7; color: "#f1efeb" }
            Txt { y: 15; height: 17; text: v.time(v.at); font.pixelSize: 11; color: "#a8a49d" }
            Txt { anchors.right: parent.right; y: 15; height: 17; text: v.time(v.length); font.pixelSize: 11; color: "#a8a49d" }
            MouseArea {
                id: seek
                width: parent.width; height: 18; enabled: !!v.p?.canSeek; hoverEnabled: true; preventStealing: true; cursorShape: Qt.PointingHandCursor
                Accessible.role: Accessible.Slider; Accessible.name: "Position"
                function to(x) { v.held = Math.max(0, Math.min(1, x / width)) * v.length }
                onPressed: e => to(e.x)
                onPositionChanged: e => { if (pressed) to(e.x) }
                onReleased: { v.p.position = v.held; v.p.updatePosition(); v.held = -1 }
                onCanceled: v.held = -1
            }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; spacing: 6; height: 44
            readonly property int loop: v.p?.loopStatus ?? 0
            readonly property int mix: v.p?.shuffle ?? 0
            id: keys
            Key { y: 6; glyph: "media-playlist-shuffle-symbolic"; name: "Shuffle"; enabled: keys.mix !== Mpris.ShuffleStatus.Unknown; on: keys.mix === Mpris.ShuffleStatus.On; onClicked: v.p.shuffle = on ? Mpris.ShuffleStatus.Off : Mpris.ShuffleStatus.On }
            Key { y: 6; glyph: "media-seek-backward-symbolic"; name: "Back 10 seconds"; enabled: !!v.p?.canSeek && v.length > 0; onClicked: v.jump(-10) }
            Key { y: 6; glyph: "media-skip-backward-symbolic"; name: "Previous"; enabled: !!v.p?.canGoPrevious; onClicked: v.p.Previous() }
            Key { size: 44; main: true; glyph: v.app.playing ? "media-playback-pause-symbolic" : "media-playback-start-symbolic"; name: v.app.playing ? "Pause" : "Play"; onClicked: v.p.PlayPause() }
            Key { y: 6; glyph: "media-skip-forward-symbolic"; name: "Next"; enabled: !!v.p?.canGoNext; onClicked: v.p.Next() }
            Key { y: 6; glyph: "media-seek-forward-symbolic"; name: "Forward 10 seconds"; enabled: !!v.p?.canSeek && v.length > 0; onClicked: v.jump(10) }
            Key { y: 6; glyph: keys.loop === Mpris.LoopStatus.Track ? "media-playlist-repeat-song-symbolic" : "media-playlist-repeat-symbolic"; name: "Repeat"; enabled: keys.loop !== Mpris.LoopStatus.Unknown; on: keys.loop > Mpris.LoopStatus.None
                onClicked: v.p.loopStatus = keys.loop === Mpris.LoopStatus.None ? Mpris.LoopStatus.Playlist : keys.loop === Mpris.LoopStatus.Playlist ? Mpris.LoopStatus.Track : Mpris.LoopStatus.None }
        }
        Column {   // every source; only when there is a choice
            width: parent.width; spacing: 4; visible: v.app.sources.length > 1
            Item {
                width: parent.width; height: 28
                Txt { x: 4; height: 28; text: "Playing from"; font.pixelSize: 12; font.weight: Font.DemiBold; color: "#a8a49d" }
                MouseArea {
                    anchors.right: parent.right; width: st.implicitWidth + 20; height: 26; visible: v.app.active > 1 || (v.app.active === 1 && !v.app.playing); hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: v.app.solo(); Accessible.role: Accessible.Button; Accessible.name: st.text
                    Rectangle { anchors.fill: parent; radius: 13; color: parent.containsMouse ? "#494745" : "#3a3937" }
                    Txt { id: st; anchors.centerIn: parent; text: "Pause others"; font.pixelSize: 12 }
                }
            }
            Repeater {
                model: v.app.sources
                delegate: Rectangle {
                    id: src
                    required property var modelData
                    readonly property var q: modelData.player
                    readonly property bool sel: v.app.same(q)
                    readonly property bool live: q?.playbackStatus === Mpris.PlaybackStatus.Playing
                    width: 320; height: 48; radius: 16; color: sel ? "#434240" : hit.containsMouse ? "#3a3937" : "#302f2e"
                    MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: v.app.pick(src.modelData.row); Accessible.role: Accessible.RadioButton; Accessible.name: src.q?.identity ?? ""; Accessible.checked: src.sel }
                    K.Icon { roundToIconSize: false; x: 10; y: 10; width: 28; height: 28; source: src.q?.iconName || "emblem-music-symbolic" }
                    Txt { x: 48; y: 6; width: 216; height: 19; text: src.q?.track || src.q?.identity || ""; font.pixelSize: 13; font.weight: src.sel ? Font.DemiBold : Font.Normal }
                    Txt { x: 48; y: 25; width: 216; height: 17; text: (src.q?.identity ?? "") + (src.live ? ", playing" : ", paused"); font.pixelSize: 12; color: src.live ? "#ead9b5" : "#a8a49d" }
                    Key { anchors.right: parent.right; anchors.rightMargin: 8; y: 8; glyph: src.live ? "media-playback-pause-symbolic" : "media-playback-start-symbolic"; name: src.live ? "Pause" : "Play"; onClicked: src.q.PlayPause() }
                }
            }
        }
    }
}
