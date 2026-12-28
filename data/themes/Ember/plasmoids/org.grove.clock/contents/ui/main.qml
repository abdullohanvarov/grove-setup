import QtQuick
import QtCore
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.notification
import org.kde.kirigami as K
import org.kde.notificationmanager as NM
PlasmoidItem {
    id: root
    preferredRepresentation: compactRepresentation
    property date now: new Date()
    property var notes: ({})
    property double endsAt: 0
    property int remain: 0
    toolTipMainText: Qt.formatDate(now, "dddd, d MMMM yyyy")
    toolTipSubText: notes[key(now)] || ""
    function key(d) { return Qt.formatDate(d, "yyyy-MM-dd") }
    function clock(s) { return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") }
    function start(min) { endsAt = Date.now() + min * 60000; remain = min * 60 }
    function save(d, text) { const n = Object.assign({}, notes); if (text.trim()) n[key(d)] = text.trim(); else delete n[key(d)]; notes = n; store.setValue("days", JSON.stringify(n)) }
    Settings { id: store; location: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/eclipse-calendar.ini" }
    Component.onCompleted: notes = JSON.parse(store.value("days", "{}"))
    Timer { running: true; repeat: true; interval: 60050 - Date.now() % 60000; onTriggered: { root.now = new Date(); interval = 60050 - Date.now() % 60000 } }
    Timer { running: root.endsAt > 0; repeat: true; interval: 1000; onTriggered: { root.remain = Math.max(0, Math.round((root.endsAt - Date.now()) / 1000)); if (!root.remain) { root.endsAt = 0; done.sendEvent() } } }
    Notification { id: done; componentName: "plasma_workspace"; eventId: "notification"; title: "Timer finished"; text: "Your countdown is done."; iconName: "chronometer" }
    NM.Notifications { id: inbox; showExpired: true; showDismissed: true; showJobs: false; showAddedDuringInhibition: true; sortMode: NM.Notifications.SortByDate; sortOrder: Qt.DescendingOrder; groupMode: NM.Notifications.GroupDisabled; limit: 40 }
    onExpandedChanged: if (root.expanded) inbox.lastRead = undefined
    compactRepresentation: MouseArea {
        NoLine {}
        Layout.minimumWidth: line.implicitWidth + 24; Layout.preferredWidth: line.implicitWidth + 24; Layout.maximumWidth: line.implicitWidth + 24
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        Accessible.role: Accessible.Button; Accessible.name: "Calendar"
        onPressed: root.expanded = !root.expanded   // on press, not release: feels instant
        Rectangle { anchors.centerIn: parent; width: parent.width; height: 26; radius: 13; color: root.expanded ? "#563d37" : parent.containsMouse ? "#45312c" : "transparent" }
        Row {
            id: line
            anchors.centerIn: parent; spacing: 10
            Txt { text: Qt.formatDate(root.now, "ddd d MMM"); color: "#d8c9c4"; font.pixelSize: 13 }
            Txt { text: Qt.locale().toString(root.now, Qt.locale().timeFormat(Locale.ShortFormat)); font.pixelSize: 13; font.weight: Font.DemiBold }
            Rectangle { visible: inbox.unreadNotificationsCount > 0; width: 7; height: 7; radius: 3.5; color: "#ff9270"; anchors.verticalCenter: parent.verticalCenter; Accessible.name: "New notifications" }
            Txt { visible: root.endsAt > 0; text: root.clock(root.remain); color: "#f6efec"; font.pixelSize: 13; font.weight: Font.DemiBold; font.features: { "tnum": 1 } }
        }
    }
    fullRepresentation: Item {
        Float {}
        Layout.minimumWidth: 680; Layout.preferredWidth: 680; Layout.maximumWidth: 680
        Layout.minimumHeight: 520; Layout.preferredHeight: 520; Layout.maximumHeight: 520
        Txt { x: 18; y: 12; height: 36; text: "Notifications"; font.pixelSize: 20; font.weight: Font.DemiBold }
        Btn { x: 306 - width; y: 12; flat: true; label: "Clear"; visible: list.count > 0; onTapped: inbox.clear(NM.Notifications.ClearExpired) }
        ListView {
            id: list
            x: 10; y: 58; width: 296; height: 452; clip: true; spacing: 6; boundsBehavior: Flickable.StopAtBounds
            model: inbox
            delegate: Rectangle {
                id: n
                required property var model
                required property int index
                width: 296; height: body.y + (body.visible ? body.height : 0) + 14; radius: 20; color: nm.containsMouse ? "#45312c" : "#392925"
                MouseArea { id: nm; anchors.fill: parent; hoverEnabled: true; cursorShape: n.model.hasDefaultAction ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: if (n.model.hasDefaultAction) { inbox.invokeDefaultAction(inbox.index(n.index, 0)); root.expanded = false } }
                K.Icon { roundToIconSize: false; x: 14; y: 13; width: 18; height: 18; source: n.model.applicationIconName || n.model.iconName || "notifications-symbolic" }
                Txt { x: 40; y: 12; height: 20; width: 150; text: n.model.applicationName || ""; font.pixelSize: 12; color: "#b5a19b" }
                Txt { anchors.right: parent.right; anchors.rightMargin: nm.containsMouse || x_.containsMouse ? 40 : 16; y: 12; height: 20; font.pixelSize: 12; color: "#b5a19b"; text: n.model.created ? Qt.locale().toString(n.model.created, root.key(n.model.created) === root.key(root.now) ? Qt.locale().timeFormat(Locale.ShortFormat) : "d MMM") : "" }
                MouseArea { id: x_; anchors.right: parent.right; anchors.rightMargin: 8; y: 8; width: 28; height: 28; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; opacity: nm.containsMouse || containsMouse ? 1 : 0; onClicked: inbox.close(inbox.index(n.index, 0)); Accessible.role: Accessible.Button; Accessible.name: "Dismiss"
                    Rectangle { anchors.fill: parent; radius: 14; color: parent.containsMouse ? "#61453e" : "transparent" }
                    K.Icon { roundToIconSize: false; anchors.centerIn: parent; width: 12; height: 12; source: "window-close-symbolic"; isMask: true; color: "#f6efec" } }
                Txt { id: sum; x: 16; y: 38; width: 264; text: n.model.summary || ""; font.pixelSize: 13; font.weight: Font.DemiBold }
                Txt { id: body; x: 16; y: sum.y + sum.height + 2; width: 264; visible: text.length > 0; text: String(n.model.body || "").replace(/<[^>]*>/g, "").trim(); font.pixelSize: 12; color: "#d8c9c4"; wrapMode: Text.Wrap; maximumLineCount: 3 }
            }
        }
        Column {
            visible: !list.count; anchors.centerIn: list; spacing: 10
            K.Icon { roundToIconSize: false; anchors.horizontalCenter: parent.horizontalCenter; width: 28; height: 28; source: "notifications-symbolic"; isMask: true; color: "#78554d" }
            Txt { text: "Nothing new"; color: "#b5a19b"; font.pixelSize: 13 }
        }
    Item {
        id: cal
        x: 316; width: 364; height: 520
        property date picked: new Date()
        property int year: picked.getFullYear()
        property int month: picked.getMonth()
        readonly property int first: Qt.locale().firstDayOfWeek % 7
        readonly property date origin: { const d = new Date(year, month, 1); return new Date(year, month, 1 - (d.getDay() - first + 7) % 7) }
        function step(n) { const d = new Date(year, month + n, 1); year = d.getFullYear(); month = d.getMonth() }
        function show(d) { if (note.activeFocus) root.save(picked, note.text); picked = d; year = d.getFullYear(); month = d.getMonth(); note.text = root.notes[root.key(d)] || "" }
        function week(d) { const t = new Date(d.getFullYear(), d.getMonth(), d.getDate()); t.setDate(t.getDate() + 3 - (t.getDay() + 6) % 7); const w = new Date(t.getFullYear(), 0, 4); return 1 + Math.round(((t - w) / 86400000 - 3 + (w.getDay() + 6) % 7) / 7) }
        function away(d) { const a = Math.round((new Date(d.getFullYear(), d.getMonth(), d.getDate()) - new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate())) / 86400000); return a === 0 ? "Today" : a === 1 ? "Tomorrow" : a === -1 ? "Yesterday" : a > 0 ? "In " + a + " days" : -a + " days ago" }
        Connections { target: root; function onExpandedChanged() { if (root.expanded) cal.show(new Date()); else root.save(cal.picked, note.text) } }
        Component.onCompleted: show(new Date())
        Txt { x: 16; y: 12; height: 36; text: Qt.locale().standaloneMonthName(cal.month); font.pixelSize: 20; font.weight: Font.DemiBold; id: mname }
        Txt { anchors.left: mname.right; anchors.leftMargin: 8; y: 12; height: 36; text: cal.year; font.pixelSize: 20; color: "#b5a19b" }
        Row {
            anchors.right: parent.right; anchors.rightMargin: 10; y: 12; spacing: 2
            Btn { flat: true; glyph: "go-previous-symbolic"; hint: "Previous month"; onTapped: cal.step(-1) }
            Btn { flat: true; label: "Today"; onTapped: cal.show(new Date()) }
            Btn { flat: true; glyph: "go-next-symbolic"; hint: "Next month"; onTapped: cal.step(1) }
        }
        Row { x: 14; y: 58; Repeater { model: 7; delegate: Txt { required property int index; width: 48; height: 22; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 12; color: "#b5a19b"; text: Qt.locale().standaloneDayName((cal.first + index) % 7, Locale.ShortFormat) } } }
        Grid {
            x: 14; y: 82; columns: 7
            Repeater {
                model: 42
                delegate: MouseArea {
                    id: day
                    required property int index
                    readonly property date date: new Date(cal.origin.getFullYear(), cal.origin.getMonth(), cal.origin.getDate() + index)
                    readonly property bool today: root.key(date) === root.key(root.now)
                    readonly property bool sel: root.key(date) === root.key(cal.picked)
                    width: 48; height: 40; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    Accessible.role: Accessible.Button; Accessible.name: Qt.formatDate(date, "d MMMM")
                    onClicked: cal.show(date)
                    Rectangle { anchors.centerIn: parent; width: 36; height: 36; radius: 18; color: day.today ? "#ff9270" : day.containsMouse ? "#4a342f" : day.sel ? "#45312c" : "transparent"; border.width: day.sel ? 2 : 0; border.color: "#ff9270" }
                    Txt { anchors.centerIn: parent; text: day.date.getDate(); font.weight: day.today ? Font.Bold : Font.Normal; color: day.today ? "#2a120c" : day.date.getMonth() !== cal.month ? "#8e655b" : "#f6efec" }
                    Rectangle { visible: !!root.notes[root.key(day.date)]; anchors.horizontalCenter: parent.horizontalCenter; y: 31; width: 5; height: 3; radius: 1.5; color: day.today ? "#2a120c" : "#d8c9c4" }
                }
            }
        }
        WheelHandler { onWheel: e => cal.step(e.angleDelta.y > 0 ? -1 : 1) }
        Rectangle {
            x: 10; y: 332; width: parent.width - 20; height: 92; radius: 20; color: "#392925"
            Txt { x: 14; y: 10; height: 20; width: 200; text: Qt.formatDate(cal.picked, "dddd, d MMMM"); font.weight: Font.DemiBold }
            Txt { anchors.right: parent.right; anchors.rightMargin: 14; y: 10; height: 20; text: cal.away(cal.picked) + ", week " + cal.week(cal.picked); font.pixelSize: 12; color: "#b5a19b" }
            Rectangle {
                x: 10; y: 42; width: parent.width - 20; height: 38; radius: 19; color: "#1a1210"; border.width: 1; border.color: note.activeFocus ? "#ff9270" : "#563d37"
                Txt { x: 16; height: parent.height; visible: !note.text && !note.activeFocus; text: "Add a note for this day"; color: "#b5a19b"; font.pixelSize: 13 }
                TextInput { id: note; x: 16; width: parent.width - 32; anchors.verticalCenter: parent.verticalCenter; clip: true; font.family: "Noto Sans"; font.pixelSize: 13; color: "#f6efec"; selectionColor: "#ff9270"; selectedTextColor: "#2a120c"; selectByMouse: true; maximumLength: 160; Accessible.name: "Note for this day"; onEditingFinished: root.save(cal.picked, text) }
            }
        }
        Rectangle {
            x: 10; y: 434; width: parent.width - 20; height: 76; radius: 20; color: "#392925"
            Txt { x: 14; y: 8; height: 20; text: "Timer"; font.weight: Font.DemiBold }
            Txt { anchors.right: parent.right; anchors.rightMargin: 14; y: 8; height: 20; visible: root.endsAt > 0; text: root.clock(root.remain) + " left"; color: "#f6efec"; font.weight: Font.DemiBold }
            Row {
                x: 10; y: 32; spacing: 6
                Repeater { model: [5, 15, 25, 45]; delegate: Btn { required property int modelData; width: 60; label: modelData + " min"; onTapped: root.start(modelData) } }
                Btn { width: 60; label: "Stop"; enabled: root.endsAt > 0; onTapped: root.endsAt = 0 }
            }
        }
    }
    }
}
