import QtQuick
import QtQml
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.mpris as Mpris
// Media player right of the clock: small in the panel, full controls and every source on click.
PlasmoidItem {
    id: root
    preferredRepresentation: compactRepresentation
    readonly property int isPlaying: Mpris.PlaybackStatus.Playing
    readonly property int isPaused: Mpris.PlaybackStatus.Paused
    readonly property var player: media.currentPlayer
    readonly property bool playing: player?.playbackStatus === isPlaying
    property var sources: []        // [{row, player}], playing or paused only
    property int active: 0          // how many play right now
    property bool shown: false
    toolTipMainText: shown ? player?.track || player?.identity || "" : ""
    toolTipSubText: !shown ? "" : sources.length > 1 ? sources.length + " sources, scroll to switch" : player?.artist || ""
    Plasmoid.status: shown ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.HiddenStatus

    // Row 0 of the model is "automatic": it follows whichever player started last.
    Mpris.Mpris2Model { id: media }
    Instantiator {
        id: all
        model: media
        delegate: QtObject {
            required property int index
            required property bool isMultiplexer
            required property var container
            readonly property int status: container?.playbackStatus ?? 0
            onStatusChanged: later.restart()
        }
        onObjectAdded: later.restart()
        onObjectRemoved: later.restart()
    }
    Timer { id: later; interval: 60; onTriggered: root.check() }     // one pass per burst of changes
    Timer { id: linger; interval: 60000; onTriggered: { root.shown = false; root.expanded = false; media.currentIndex = 0 } }
    function check() {
        const found = []; let n = 0
        for (let i = 0; i < all.count; i++) {
            const o = all.objectAt(i)
            if (!o || o.isMultiplexer || !o.container) continue
            if (o.status === isPlaying) n++
            if (o.status === isPlaying || o.status === isPaused) found.push({ row: o.index, player: o.container })
        }
        sources = found; active = n
        const st = player?.playbackStatus
        // Let go of a hand-picked source once it stops, or when it is paused and something else plays.
        if (media.currentIndex !== 0 && ((st !== isPlaying && st !== isPaused) || (st === isPaused && n > 0 && !expanded))) media.currentIndex = 0
        if (n) { linger.stop(); shown = true }
        else if (!found.length) { linger.stop(); shown = false; expanded = false }
        else if (shown && !linger.running) linger.start()             // paused: stay a minute
    }
    onExpandedChanged: if (!expanded) later.restart()
    function pick(row) { media.currentIndex = row }
    function step(d) {
        if (sources.length < 2) return
        const at = sources.findIndex(s => s.player === player || (s.player.identity === player?.identity && s.player.instancePid === player?.instancePid))
        pick(sources[(at + d + sources.length) % sources.length].row)
    }
    function same(p) { return p === player }
    function solo() { for (const s of sources) if (!same(s.player) && s.player.playbackStatus === isPlaying) s.player.Pause() }

    compactRepresentation: Item {
        NoLine {}
        readonly property real w: view.item ? view.item.width + 8 : 0
        Layout.minimumWidth: w; Layout.preferredWidth: w; Layout.maximumWidth: w
        Loader {   // nothing exists while no media plays
            id: view
            anchors.centerIn: parent; active: root.shown
            sourceComponent: MouseArea {
                id: chip
                width: play.x + play.width + 2; height: 28; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                Accessible.role: Accessible.Button; Accessible.name: "Media controls"
                onPressed: root.expanded = !root.expanded   // on press, not release: feels instant
                onWheel: e => root.step(e.angleDelta.y > 0 ? -1 : 1)
                Rectangle { anchors.fill: parent; radius: 9; color: root.expanded ? "#375060" : chip.containsMouse || play.containsMouse ? "#409eafb9" : "#1cedf3f6" }
                Cover { x: 4; y: 4; width: 20; height: 20; art: root.player?.artUrl ?? ""; icon: root.player?.iconName ?? "" }
                Txt { id: label; x: 30; height: 28; width: Math.min(Math.ceil(implicitWidth), 110); text: root.player?.track || root.player?.identity || ""; font.pixelSize: 12; color: root.playing ? "#edf3f6" : "#9eafb9" }
                Rectangle {   // more than one source
                    id: more
                    visible: root.sources.length > 1
                    x: label.x + label.width + 5; y: 7; width: visible ? 16 : 0; height: 14; radius: 7; color: "#8fd3ee"
                    Txt { anchors.centerIn: parent; text: root.sources.length; font.pixelSize: 10; font.weight: Font.Bold; color: "#0f1f29" }
                }
                Key { id: play; x: more.x + more.width + 1; y: 2; size: 24; glyph: root.playing ? "media-playback-pause-symbolic" : "media-playback-start-symbolic"; name: root.playing ? "Pause" : "Play"; onClicked: root.player.PlayPause() }
            }
        }
    }
    fullRepresentation: Player { app: root }
}
