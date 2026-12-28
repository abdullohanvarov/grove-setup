import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as K
import org.kde.milou as Milou
// Spotlight-style search. Meta opens it: Plasma sends Meta to the first widget that provides a launcher menu.
PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    toolTipMainText: "Search"
    toolTipSubText: "Press Meta"
    property double closedAt: 0
    function show() {
        const g = Plasmoid.containment.screenGeometry
        input.clear(); box.fox = false
        const w = box.width + win.margins.left + win.margins.right   // win.width is 0 before the first open
        win.x = g.x + Math.round((g.width - w) / 2)
        win.y = g.y + Math.round(g.height * .2)
        win.visible = true
        win.requestActivate()
        input.forceActiveFocus()
    }
    function toggle() { if (win.visible) win.visible = false; else if (Date.now() - closedAt > 180) show() }
    Connections { target: Plasmoid; function onActivated() { root.toggle() } }

    fullRepresentation: MouseArea {
        Layout.minimumWidth: 34; Layout.preferredWidth: 34; Layout.maximumWidth: 34
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        Accessible.role: Accessible.Button; Accessible.name: "Search"
        onPressed: root.toggle()
        Rectangle { anchors.centerIn: parent; width: 30; height: 26; radius: 9; color: win.visible ? "#ff9270" : parent.containsMouse ? "#40b5a19b" : "transparent" }
        K.Icon { roundToIconSize: false; anchors.centerIn: parent; width: 18; height: 18; source: "search-symbolic"; isMask: true; color: win.visible ? "#2a120c" : "#f6efec" }
    }

    PlasmaCore.Dialog {
        id: win
        type: PlasmaCore.Dialog.AppletPopup
        location: PlasmaCore.Types.Floating
        flags: Qt.WindowStaysOnTopHint | Qt.FramelessWindowHint
        hideOnWindowDeactivate: true
        backgroundHints: PlasmaCore.Dialog.SolidBackground
        onVisibleChanged: if (!visible) { root.closedAt = Date.now(); input.clear(); box.fox = false }
        mainItem: Item {
            id: box
            readonly property string query: input.text.trim()
            property bool fox: false   // Space on an empty box: search in Firefox
            readonly property bool open: query.length > 0 && !fox
            width: 660
            height: 52 + (open ? body.height + 10 : 0)
            function web() {
                if (!query) return
                const site = /^(https?:\/\/\S+|localhost(:\d+)?(\/\S*)?|([\w-]+\.)+[a-z]{2,}(:\d+)?(\/\S*)?)$/i.test(query)   // an address opens directly
                Qt.openUrlExternally(!site || !fox ? "https://www.google.com/search?q=" + encodeURIComponent(query) : /^https?:/i.test(query) ? query : (/^localhost/i.test(query) ? "http://" : "https://") + query)
                win.visible = false
            }
            function run() {
                if (fox) return web()
                if (!open) return
                if (list.count && list.currentIndex >= 0) { if (results.run(results.index(list.currentIndex, 0))) win.visible = false }
                else if (results.querying) list.pending = true
                else web()
            }
            function press(e) {
                e.accepted = true
                if (e.key === Qt.Key_Space && !input.text && !box.fox) box.fox = true
                else if (e.key === Qt.Key_Backspace && !input.text && box.fox) box.fox = false
                else if (e.key === Qt.Key_Escape) { if (input.text) input.clear(); else if (box.fox) box.fox = false; else win.visible = false }
                else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) list.incrementCurrentIndex()
                else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) list.decrementCurrentIndex()
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { if (e.modifiers & Qt.ControlModifier) box.web(); else box.run() }
                else e.accepted = false
            }
            K.Icon { roundToIconSize: false; x: 12; y: 14; width: 24; height: 24; source: box.fox ? "firefox-esr" : "search-symbolic"; isMask: !box.fox; color: box.fox ? "transparent" : "#b5a19b" }
            Txt { x: 50; height: 52; visible: !input.text; text: box.fox ? "Search in Firefox" : "Search apps, files, settings or the web"; font.pixelSize: 20; color: "#aa837a" }
            TextInput {
                id: input
                x: 50; width: parent.width - 100; height: 52; verticalAlignment: TextInput.AlignVCenter; clip: true; focus: true
                font.family: "Noto Sans"; font.pixelSize: 20; color: "#f6efec"; selectionColor: "#ff9270"; selectedTextColor: "#2a120c"; selectByMouse: true
                Accessible.name: "Search"
                onTextChanged: list.pending = false
                Keys.onPressed: e => box.press(e)
            }
            MouseArea {
                visible: input.text.length > 0; anchors.right: parent.right; anchors.rightMargin: 8; y: 10; width: 32; height: 32
                hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { input.clear(); input.forceActiveFocus() }
                Accessible.role: Accessible.Button; Accessible.name: "Clear"
                Rectangle { anchors.fill: parent; radius: 16; color: parent.containsMouse ? "#563d37" : "transparent" }
                K.Icon { roundToIconSize: false; anchors.centerIn: parent; width: 14; height: 14; source: "window-close-symbolic"; isMask: true; color: "#b5a19b" }
            }
            Column {
                id: body
                y: 56; width: parent.width; visible: box.open; spacing: 6
                Rectangle { width: parent.width; height: 1; color: "#48332e" }
                ListView {
                    id: list
                    property bool pending: false   // Enter pressed before the first result arrived
                    width: parent.width; clip: true; boundsBehavior: Flickable.StopAtBounds
                    height: Math.min(contentHeight, 430); visible: count > 0
                    keyNavigationWraps: true; highlightMoveDuration: 0; highlightResizeDuration: 0
                    model: Milou.ResultsModel {
                        id: results
                        limit: 12
                        queryString: box.fox ? "" : box.query
                        onQueryStringChangeRequested: (q, pos) => { input.text = q; input.cursorPosition = pos >= 0 ? pos : q.length }
                        onModelReset: list.currentIndex = 0
                        onRowsInserted: {
                            if (list.currentIndex <= 0) Qt.callLater(() => { list.currentIndex = 0; list.positionViewAtBeginning() })
                            if (list.pending) { list.pending = false; Qt.callLater(box.run) }
                        }
                        onQueryStringChanged: list.currentIndex = 0
                    }
                    section.property: "category"
                    section.criteria: ViewSection.FullString
                    section.delegate: Txt { required property string section; width: list.width; height: 28; leftPadding: 12; text: section; font.pixelSize: 12; font.weight: Font.DemiBold; color: "#b5a19b" }
                    highlight: Rectangle { radius: 14; color: "#503933" }
                    delegate: Item {
                        id: row
                        required property var model
                        required property int index
                        readonly property bool current: ListView.isCurrentItem
                        readonly property string sub: String(model.subtext || "")
                        width: list.width; height: 48
                        K.Icon { roundToIconSize: false; x: 12; anchors.verticalCenter: parent.verticalCenter; width: 32; height: 32; source: row.model.decoration; animated: false }
                        Txt { x: 56; width: Math.min(implicitWidth, row.width - 130); height: row.sub ? 22 : 48; y: row.sub ? 4 : 0; text: String(row.model.display || ""); font.pixelSize: 14; font.weight: Font.Medium }
                        Txt { x: 56; y: 24; height: 18; width: row.width - 130; visible: row.sub.length > 0; text: row.sub; font.pixelSize: 12; color: "#b5a19b"; elide: Text.ElideMiddle }
                        Txt { anchors.right: parent.right; anchors.rightMargin: 14; height: parent.height; visible: row.current; text: "Enter"; font.pixelSize: 12; color: "#ff9270" }
                        MouseArea {
                            property point last
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            Accessible.role: Accessible.Button; Accessible.name: String(row.model.display || "")
                            // Only a real mouse move selects, not results sliding under a resting pointer.
                            onPositionChanged: e => { const p = mapToGlobal(e.x, e.y); if (last.x !== 0 && (p.x !== last.x || p.y !== last.y)) list.currentIndex = row.index; last = p }
                            onClicked: { list.currentIndex = row.index; box.run() }
                        }
                    }
                }
                MouseArea {
                    width: parent.width; height: 40; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: box.web()
                    Accessible.role: Accessible.Button; Accessible.name: "Search the web"
                    Rectangle { anchors.fill: parent; radius: 14; color: parent.containsMouse || !list.count ? "#45312c" : "transparent" }
                    K.Icon { roundToIconSize: false; x: 18; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; source: "globe-symbolic"; fallback: "internet-services-symbolic"; isMask: true; color: "#b5a19b" }
                    Txt { x: 56; height: 40; width: parent.width - 170; text: "Search the web for “" + box.query + "”"; font.pixelSize: 13; color: "#d8c9c4" }
                    Txt { anchors.right: parent.right; anchors.rightMargin: 14; height: 40; text: list.count ? "Ctrl+Enter" : "Enter"; font.pixelSize: 12; color: "#b5a19b" }
                }
            }
        }
    }
}
