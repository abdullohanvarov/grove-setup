import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5

PlasmoidItem {
    id: root
    readonly property string engine: "python3 \"$HOME/.local/share/grove-setup/engine/setup.py\""
    readonly property string pics: Qt.resolvedUrl("../data/").toString()
    readonly property var themes: [["Dune", "#f4b48c", "#151a2d"], ["Grove", "#a9dc9b", "#17201d"], ["Frost", "#8fd3ee", "#172228"], ["Ember", "#ff9270", "#241a17"], ["Bloom", "#f5a3c3", "#261926"], ["Ink", "#ead9b5", "#1e1e1d"]]
    readonly property var parts: [
        ["look", "Colors, icons and wallpaper", "All six themes come along; switch any time"],
        ["panel", "Top panel and dock", "Workspaces, app name, clock, tray and a floating dock"],
        ["controls", "Control center", "Wi-Fi, Bluetooth, sound and more in one popup"],
        ["search", "Spotlight search", "Opens with the Meta key, replaces KRunner"],
        ["media", "Media player", "Shows in the panel while something plays"],
        ["motion", "Faster animations", "Quick, light window and popup motion"],
        ["keys", "Tiling shortcuts", "Meta + arrows, also across monitors"],
        ["dolphin", "Dolphin", "Cleaner toolbar and sidebar"],
        ["grub", "Boot menu", "Dune look for GRUB", true],
        ["plymouth", "Boot animation", "A small moon on black", true],
        ["sddm", "Login screen", "Dune look for SDDM", true]]
    property int theme: 0
    property var off: ({})
    property var has: ({ ok: true })
    property string stage: "choose"      // choose, work, done
    property var st: ({ text: "", at: 0, of: 1, notes: [], error: "" })
    property bool undoing: false
    readonly property color accent: themes[theme][1]
    readonly property color ink: themes[theme][2]
    readonly property color soft: Qt.tint(ink, Qt.rgba(1, 1, 1, .07))
    readonly property color text: "#f2f1f5"
    readonly property color dim: Qt.rgba(.95, .95, .97, .62)
    function on(k) { return !off[k] && has[k] !== false }
    function flip(k) {
        const o = Object.assign({}, off), inPanel = ["controls", "search", "media"]; o[k] = !o[k]
        if (k === "panel" && o.panel) inPanel.forEach(i => o[i] = true)
        if (inPanel.includes(k) && !o[k]) o.panel = false
        off = o
    }
    readonly property var chosen: parts.filter(p => on(p[0])).map(p => p[0])
    function go(cmd) { undoing = cmd === "undo"; st = { text: "Starting", at: 0, of: 1, notes: [], error: "" }; stage = "work"; sh.run("rm -f ~/.cache/grove-setup/status.json; mkdir -p ~/.cache/grove-setup; setsid -f " + engine + " " + cmd + " > ~/.cache/grove-setup/log 2>&1") }

    P5.DataSource {
        id: sh; engine: "executable"
        function run(c) { connectSource(c) }
        onNewData: (src, d) => {
            disconnectSource(src)
            if (src.includes(" info")) { try { root.has = JSON.parse(d.stdout); const i = root.themes.findIndex(t => t[0] === root.has.current); if (i > 0) root.theme = i } catch (e) {} }
            else if (src.startsWith("cat ")) { try { root.st = JSON.parse(d.stdout); if (root.st.done) { root.stage = "done"; run(root.engine + " info") } } catch (e) {} }
        }
    }
    Timer { interval: 400; repeat: true; running: root.stage === "work"; onTriggered: sh.run("cat ~/.cache/grove-setup/status.json #" + Date.now()) }
    Component.onCompleted: sh.run(engine + " info")
    preferredRepresentation: fullRepresentation

    component T: Text { color: root.text; font.family: "Noto Sans"; font.pixelSize: 14; elide: Text.ElideRight }
    component Btn: Rectangle {
        id: b
        property string label; property bool main: false; signal tapped()
        implicitWidth: t.implicitWidth + 44; implicitHeight: 42; radius: 21; activeFocusOnTab: true
        color: main ? (enabled ? Qt.lighter(root.accent, m.containsMouse ? 1.1 : 1) : root.soft) : m.containsMouse ? root.soft : "transparent"
        border.width: activeFocus ? 2 : 0; border.color: root.text; opacity: enabled ? 1 : .5
        T { id: t; anchors.centerIn: parent; text: b.label; color: b.main && b.enabled ? root.ink : root.text; font.weight: Font.DemiBold }
        MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.tapped() }
        Keys.onReturnPressed: tapped(); Keys.onSpacePressed: tapped()
        Accessible.role: Accessible.Button; Accessible.name: label; Accessible.onPressAction: tapped()
    }

    fullRepresentation: Rectangle {
        Layout.minimumWidth: 860; Layout.minimumHeight: 650; Layout.preferredWidth: 920; Layout.preferredHeight: 700; implicitWidth: 920; implicitHeight: 700
        color: root.ink
        Behavior on color { ColorAnimation { duration: 180 } }

        ColumnLayout {
            anchors { fill: parent; margins: 24 }
            spacing: 12; visible: root.stage === "choose"
            T { text: "Pick a look"; font.pixelSize: 24; font.weight: Font.DemiBold }
            RowLayout {
                spacing: 12; Layout.fillWidth: true
                Repeater {
                    model: root.themes
                    ColumnLayout {
                        id: card
                        required property int index; required property var modelData
                        spacing: 6; Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.minimumWidth: 0
                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredHeight: width * .62; radius: 12; color: "transparent"; activeFocusOnTab: true
                            border.width: root.theme === card.index || activeFocus ? 3 : 0; border.color: activeFocus ? root.text : root.accent
                            Image { anchors { fill: parent; margins: 5 } source: root.pics + card.modelData[0] + ".jpg"; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.theme = card.index }
                            Keys.onReturnPressed: root.theme = card.index; Keys.onSpacePressed: root.theme = card.index
                            Accessible.role: Accessible.RadioButton; Accessible.name: card.modelData[0]; Accessible.checked: root.theme === card.index
                        }
                        T { text: card.modelData[0]; Layout.alignment: Qt.AlignHCenter; color: root.theme === card.index ? root.accent : root.dim; font.weight: Font.DemiBold }
                    }
                }
            }
            RowLayout {
                Layout.topMargin: 2
                T { text: "What to set up"; font.pixelSize: 18; font.weight: Font.DemiBold; Layout.fillWidth: true }
                Btn { label: root.chosen.length ? "Clear all" : "Select all"; implicitHeight: 32; onTapped: { const o = {}; if (root.chosen.length) root.parts.forEach(p => o[p[0]] = true); root.off = o } }
            }
            GridLayout {
                columns: 2; columnSpacing: 12; rowSpacing: 6; Layout.fillWidth: true
                Repeater {
                    model: root.parts
                    Rectangle {
                        id: row
                        required property var modelData
                        readonly property bool can: root.has[modelData[0]] !== false
                        readonly property bool on: root.on(modelData[0]) && !root.off[modelData[0]]
                        Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.preferredHeight: 45; radius: 12; color: root.soft; opacity: can ? 1 : .45; activeFocusOnTab: can
                        border.width: activeFocus ? 2 : 0; border.color: root.text
                        RowLayout {
                            anchors { fill: parent; leftMargin: 14; rightMargin: 14 } spacing: 12
                            Rectangle {
                                Layout.preferredWidth: 22; Layout.preferredHeight: 22; radius: 7; color: row.on ? root.accent : "transparent"; border.width: row.on ? 0 : 2; border.color: root.dim
                                Rectangle { visible: row.on; x: 5; y: 11; width: 7; height: 2.4; radius: 1; rotation: 45; color: root.ink }
                                Rectangle { visible: row.on; x: 7.5; y: 9.6; width: 11; height: 2.4; radius: 1; rotation: -50; color: root.ink }
                            }
                            ColumnLayout {
                                spacing: 0; Layout.fillWidth: true
                                T { text: row.modelData[1]; font.weight: Font.DemiBold; Layout.fillWidth: true }
                                T { text: row.can ? row.modelData[2] : "Not used by this system"; color: root.dim; font.pixelSize: 12; Layout.fillWidth: true }
                            }
                            T { visible: !!row.modelData[3] && row.can; text: "needs password"; color: root.dim; font.pixelSize: 11 }
                        }
                        MouseArea { anchors.fill: parent; enabled: row.can; cursorShape: Qt.PointingHandCursor; onClicked: root.flip(row.modelData[0]) }
                        Keys.onSpacePressed: root.flip(modelData[0]); Keys.onReturnPressed: root.flip(modelData[0])
                        Accessible.role: Accessible.CheckBox; Accessible.name: modelData[1]; Accessible.checked: on
                    }
                }
            }
            Item { Layout.fillHeight: true }
            RowLayout {
                spacing: 10; Layout.fillWidth: true
                T { Layout.fillWidth: true; color: root.dim; font.pixelSize: 12; wrapMode: Text.Wrap; maximumLineCount: 2
                    text: root.has.ok ? "Your current panels are replaced. Everything is saved first and can be undone." : "This needs KDE Plasma 6. You have " + root.has.plasma + "." }
                Btn { visible: !!root.has.undo; label: "Undo everything"; onTapped: root.go("undo") }
                Btn { main: true; enabled: root.has.ok && root.chosen.length > 0; label: root.chosen.length === root.parts.filter(p => root.has[p[0]] !== false).length ? "Apply everything" : "Apply " + root.chosen.length + (root.chosen.length === 1 ? " part" : " parts")
                    onTapped: root.go("apply --theme " + root.themes[root.theme][0] + " --parts " + root.chosen.join(",")) }
            }
        }

        ColumnLayout {
            anchors.centerIn: parent; width: Math.min(parent.width - 80, 560); spacing: 18; visible: root.stage !== "choose"
            T { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; font.pixelSize: 26; font.weight: Font.DemiBold
                text: root.st.error ? "It stopped early" : root.stage === "done" ? (root.undoing ? "Your old desktop is back" : "Your desktop is ready") : root.st.text }
            Rectangle {
                visible: root.stage === "work"; Layout.fillWidth: true; Layout.preferredHeight: 6; radius: 3; color: root.soft
                Rectangle { height: 6; radius: 3; color: root.accent; width: parent.width * Math.min(1, (root.st.at + .3) / Math.max(1, root.st.of)); Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } } }
            }
            T { visible: root.stage === "work"; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; color: root.dim; wrapMode: Text.Wrap; text: "The panel disappears for a few seconds. That is normal." }
            T { visible: root.stage === "done"; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; color: root.dim; wrapMode: Text.Wrap; maximumLineCount: 6
                text: root.st.error || (root.undoing ? "Log out and in once to finish." : "Log out and in once so every app picks up the new look.") }
            Repeater { model: root.stage === "done" ? root.st.notes : []
                Rectangle { required property string modelData; Layout.fillWidth: true; Layout.preferredHeight: n.implicitHeight + 20; radius: 12; color: root.soft
                    T { id: n; anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 } text: parent.modelData; wrapMode: Text.Wrap; font.pixelSize: 13 } } }
            Btn { visible: root.stage === "done"; Layout.alignment: Qt.AlignHCenter; main: true; label: "Back"; onTapped: root.stage = "choose" }
        }
    }
}
