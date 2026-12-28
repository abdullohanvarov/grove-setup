import QtQuick
import QtQuick.Effects
Item {
    id: root
    width: 1920; height: 1080
    readonly property real k: Math.max(.6, Math.min(width / 1920, height / 1080))
    property int session: Math.max(0, sessionModel.lastIndex)
    property int user: Math.max(0, userModel.lastIndex)
    property bool busy: false
    property bool failed: false
    property var who: null
    property string sessionName: ""
    function sync() { who = users.itemAt(user); sessionName = sessions.itemAt(session)?.title ?? "" }   // items appear after the first frame
    onUserChanged: sync(); onSessionChanged: sync(); Component.onCompleted: sync()
    function enter() { if (busy || !who) return; busy = true; failed = false; sddm.login(who.login, pass.text, session) }
    Connections {
        target: sddm
        function onLoginFailed() { root.busy = false; root.failed = true; pass.text = ""; pass.forceActiveFocus(); shake.restart() }
        function onLoginSucceeded() { root.busy = true; cover.opacity = 1 }
    }
    Repeater { id: users; model: userModel; onItemAdded: Qt.callLater(root.sync); delegate: Item { required property var model; readonly property string login: model.name; readonly property string full: model.realName || model.name; readonly property string face: model.icon || "" } }
    Repeater { id: sessions; model: sessionModel; onItemAdded: Qt.callLater(root.sync); delegate: Item { required property var model; readonly property string title: model.name } }
    Rectangle { anchors.fill: parent; color: "#080c1e" }
    Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; verticalAlignment: Image.AlignBottom; source: "background.png" }
    MouseArea { anchors.fill: parent; onClicked: { menu.visible = false; pass.forceActiveFocus() } }
    Image { source: "moon.png"; x: root.width * .78 - width / 2; y: root.height * .2 - height / 2; opacity: ui.opacity }

    Item {
        id: ui
        width: root.width / root.k; height: root.height / root.k; scale: root.k; transformOrigin: Item.TopLeft
        opacity: 0
        NumberAnimation on opacity { from: 0; to: 1; duration: 700; easing.type: Easing.OutCubic }
        // time
        Column {
            anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * .12; spacing: 2
            property date now: new Date()
            id: clock
            Timer { interval: 1000; running: true; repeat: true; onTriggered: clock.now = new Date() }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(clock.now, "h:mm AP").replace(/ .*/, ""); color: "#f1f0f5"; font.family: "Noto Sans"; font.pixelSize: 112; font.weight: Font.DemiBold; font.letterSpacing: -3 }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(clock.now, "dddd, d MMMM"); color: "#c9cbdc"; font.family: "Noto Sans"; font.pixelSize: 22 }
        }
        // person and password
        Column {
            anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * .44; spacing: 16
            Item {
                anchors.horizontalCenter: parent.horizontalCenter; width: 124; height: 124
                Rectangle { anchors.fill: parent; radius: 62; color: "#323e6b"; border.width: 3; border.color: "#f4b48c" }
                Text { anchors.centerIn: parent; visible: face.status !== Image.Ready; text: (root.who?.full ?? "?").charAt(0); color: "#f1f0f5"; font.family: "Noto Sans"; font.pixelSize: 48; font.weight: Font.DemiBold }
                Rectangle { id: mask; width: 112; height: 112; radius: 56; visible: false; layer.enabled: true; layer.smooth: true }
                Image { id: face; anchors.centerIn: parent; width: 112; height: 112; sourceSize: Qt.size(224, 224); fillMode: Image.PreserveAspectCrop; source: root.who?.face ?? ""; visible: status === Image.Ready; layer.enabled: true; layer.effect: MultiEffect { maskEnabled: true; maskSource: mask; maskThresholdMin: .5; maskSpreadAtMin: 1 } }
                MouseArea { anchors.fill: parent; enabled: users.count > 1; cursorShape: Qt.PointingHandCursor; onClicked: { root.user = (root.user + 1) % users.count; pass.text = ""; root.failed = false } }
            }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.who?.full ?? ""; color: "#f1f0f5"; font.family: "Noto Sans"; font.pixelSize: 24; font.weight: Font.DemiBold }
            Rectangle {
                id: box
                anchors.horizontalCenter: parent.horizontalCenter; width: 340; height: 52; radius: 26; color: "#cc151a2d"
                border.width: root.failed ? 2 : 1; border.color: root.failed ? "#ff9a94" : pass.activeFocus ? "#f4b48c" : "#40f1f0f5"
                transform: Translate { id: slide }
                SequentialAnimation { id: shake; loops: 2; NumberAnimation { target: slide; property: "x"; to: 9; duration: 45 } NumberAnimation { target: slide; property: "x"; to: -9; duration: 80 } NumberAnimation { target: slide; property: "x"; to: 0; duration: 45 } }
                Text { x: 22; anchors.verticalCenter: parent.verticalCenter; visible: !pass.text; text: "Password"; color: "#a3a7c0"; font.family: "Noto Sans"; font.pixelSize: 16 }
                TextInput {
                    id: pass
                    x: 22; width: parent.width - 118; anchors.verticalCenter: parent.verticalCenter; clip: true; focus: true; enabled: !root.busy
                    echoMode: eye.shown ? TextInput.Normal : TextInput.Password; passwordCharacter: "•"; color: "#f1f0f5"; selectionColor: "#4a5790"; font.family: "Noto Sans"; font.pixelSize: 17
                    onAccepted: root.enter(); onTextEdited: root.failed = false
                    Accessible.name: "Password"
                    Component.onCompleted: forceActiveFocus()
                }
                MouseArea { id: eye; property bool shown: false; visible: pass.text.length > 0; x: parent.width - 90; width: 40; height: parent.height; cursorShape: Qt.PointingHandCursor; onClicked: shown = !shown; Image { anchors.centerIn: parent; width: 20; height: 20; sourceSize: Qt.size(40, 40); source: "view-visible.svg"; opacity: eye.shown ? 1 : .55 } }
                Rectangle {
                    x: parent.width - 46; y: 6; width: 40; height: 40; radius: 20; color: go.containsMouse ? "#fbcaa8" : "#f4b48c"; opacity: root.busy ? .5 : 1
                    Image { anchors.centerIn: parent; width: 20; height: 20; sourceSize: Qt.size(40, 40); source: "go-dark.svg" }
                    MouseArea { id: go; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.enter(); Accessible.role: Accessible.Button; Accessible.name: "Log in" }
                }
            }
            Text { anchors.horizontalCenter: parent.horizontalCenter; height: 20; text: root.busy ? "Signing in" : root.failed ? "Wrong password, try again" : keyboard.capsLock ? "Caps Lock is on" : ""; color: root.failed ? "#ff9a94" : "#f7dc94"; font.family: "Noto Sans"; font.pixelSize: 14 }
        }
        // session, bottom left
        Rectangle {
            id: pick
            x: 40; y: parent.height - 84; width: pickText.implicitWidth + 62; height: 44; radius: 22; color: pm.containsMouse ? "#4a5790" : "#b3212947"; visible: sessions.count > 0
            Text { id: pickText; x: 20; anchors.verticalCenter: parent.verticalCenter; text: root.sessionName; color: "#f1f0f5"; font.family: "Noto Sans"; font.pixelSize: 14 }
            Image { anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14; sourceSize: Qt.size(28, 28); source: "go-down.svg"; rotation: 180 }
            MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: menu.visible = !menu.visible }
        }
        Rectangle {
            id: menu
            visible: false; x: 40; y: pick.y - height - 10; width: 280; height: list.implicitHeight + 16; radius: 20; color: "#f2151a2d"; border.width: 1; border.color: "#30f1f0f5"
            Column {
                id: list
                x: 8; y: 8; width: parent.width - 16
                Repeater {
                    model: sessionModel
                    delegate: Rectangle {
                        required property var model
                        required property int index
                        width: list.width; height: 40; radius: 14; color: index === root.session ? "#323e6b" : lm.containsMouse ? "#212947" : "transparent"
                        Text { x: 14; width: parent.width - 28; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; text: parent.model.name; color: "#f1f0f5"; font.family: "Noto Sans"; font.pixelSize: 14 }
                        MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; onClicked: { root.session = parent.index; menu.visible = false; pass.forceActiveFocus() } }
                    }
                }
            }
        }
        Text {   // keyboard layout, only when there is a choice
            readonly property var l: keyboard.layouts
            visible: !!l && l.length > 1; x: pick.x + pick.width + 20; y: pick.y; height: 44; verticalAlignment: Text.AlignVCenter
            text: visible ? l[keyboard.currentLayout].longName : ""; color: "#c9cbdc"; font.family: "Noto Sans"; font.pixelSize: 14
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: keyboard.currentLayout = (keyboard.currentLayout + 1) % parent.l.length }
        }
        Row {
            x: parent.width - width - 32; y: parent.height - 108; spacing: 4
            Round { icon: "sleep.svg"; label: "Sleep"; visible: sddm.canSuspend; onTapped: sddm.suspend() }
            Round { icon: "restart.svg"; label: "Restart"; visible: sddm.canReboot; onTapped: sddm.reboot() }
            Round { icon: "system-shutdown.svg"; label: "Shut down"; visible: sddm.canPowerOff; onTapped: sddm.powerOff() }
        }
    }
    Rectangle {   // fades in from the black boot screen, and back to black after signing in
        id: cover
        anchors.fill: parent; z: 100; color: "#000"; visible: opacity > 0
        Component.onCompleted: opacity = 0
        Behavior on opacity { NumberAnimation { duration: 320; easing.type: Easing.OutQuad } }
    }
}
