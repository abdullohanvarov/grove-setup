import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as K
import org.kde.kcmutils as KCM
import org.kde.notificationmanager as NM
import org.kde.plasma.networkmanagement as Net
import org.kde.plasma.plasma5support as P5
import org.kde.bluezqt as Bluez
import org.kde.plasma.private.brightnesscontrolplugin
import org.kde.plasma.private.batterymonitor
import org.kde.plasma.private.battery
import org.kde.plasma.private.sessions as Sessions
import org.kde.plasma.private.volume
PlasmoidItem {
    id: root
    preferredRepresentation: compactRepresentation
    toolTipMainText: "Control Center"
    toolTipSubText: "Scroll to change volume"
    readonly property var sink: PreferredDevice.sink
    readonly property var mic: PreferredDevice.source
    readonly property bool muted: config.globalMute || (sink?.muted ?? true)
    readonly property real level: (sink?.volume ?? 0) / PulseAudio.NormalVolume
    readonly property string soundIcon: muted || level === 0 ? "audio-volume-muted-symbolic" : level < .5 ? "audio-volume-low-symbolic" : "audio-volume-high-symbolic"
    GlobalConfig { id: config }
    Net.EnabledConnections { id: net }
    Net.WirelessStatus { id: wifi }
    Net.ConnectionIcon { id: netIcon }
    Net.Handler { id: netHandler }
    BatteryControlModel { id: battery }
    P5.DataSource { id: sh; engine: "executable"; onNewData: s => disconnectSource(s) }
    function setVolume(v) { if (sink) { sink.volume = Math.round(v * PulseAudio.NormalVolume); if (sink.muted && v > 0) sink.muted = false } }
    function settings(k) { expanded = false; KCM.KCMLauncher.openSystemSettings(k) }
    compactRepresentation: MouseArea {
        Layout.minimumWidth: row.implicitWidth + 24; Layout.preferredWidth: row.implicitWidth + 24; Layout.maximumWidth: row.implicitWidth + 24
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        Accessible.role: Accessible.Button; Accessible.name: "Control Center"
        onPressed: root.expanded = !root.expanded   // on press, not release: feels instant
        onWheel: e => root.setVolume(Math.max(0, Math.min(1, root.level + (e.angleDelta.y > 0 ? .04 : -.04))))
        NoLine {}
        Rectangle { anchors.centerIn: parent; width: parent.width - 4; height: 26; radius: 9; color: root.expanded ? "#563d37" : parent.containsMouse ? "#40b5a19b" : "transparent"; Behavior on color { ColorAnimation { duration: 120 } } }
        Row {
            id: row
            readonly property color ink: "#f6efec"
            anchors.centerIn: parent; spacing: 12
            K.Icon { roundToIconSize: false; width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter; source: netIcon.connectionIcon; isMask: true; color: row.ink }
            K.Icon { roundToIconSize: false; width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter; source: root.soundIcon; isMask: true; color: row.ink }
            Item {   // battery drawn to scale
                visible: battery.hasInternalBatteries; anchors.verticalCenter: parent.verticalCenter; width: 27; height: 13
                readonly property color fill: battery.pluggedIn ? "#ff9270" : battery.percent <= 15 ? "#ff8a94" : row.ink
                Rectangle { width: 24; height: 13; radius: 4; color: "transparent"; border.width: 1; border.color: row.ink; opacity: .6 }
                Rectangle { x: 2; y: 2; height: 9; radius: 2; width: Math.max(2, 20 * battery.percent / 100); color: parent.fill }
                Rectangle { x: 25; y: 4; width: 2; height: 5; radius: 1; color: row.ink; opacity: .6 }
            }
            Txt { visible: battery.hasInternalBatteries; anchors.verticalCenter: parent.verticalCenter; text: battery.percent + "%"; font.pixelSize: 13; font.weight: Font.DemiBold; color: row.ink }
        }
    }
    fullRepresentation: Item {
        id: panel
        Layout.minimumWidth: 384; Layout.preferredWidth: 384; Layout.maximumWidth: 384
        Layout.minimumHeight: main.implicitHeight + 22; Layout.preferredHeight: main.implicitHeight + 22; Layout.maximumHeight: main.implicitHeight + 22
        property string page: ""
        property date now: new Date()
        Connections { target: root; function onExpandedChanged() { panel.page = ""; panel.now = new Date() } }
        NM.Settings { id: prefs }
        readonly property bool quiet: prefs.notificationsInhibitedUntil > now
        readonly property string mode: power.activeProfile
        ScreenBrightnessControl { id: light; isSilent: true }
        NightLightControl { id: night }
        PowerProfilesControl { id: power; isSilent: root.expanded }
        InhibitionControl { id: awake; isSilent: root.expanded }
        Sessions.SessionManagement { id: session }
        function bluetooth(on) { Bluez.Manager.bluetoothBlocked = !on; Bluez.Manager.adapters.forEach(a => a.powered = on) }
        function span(ms) { const m = Math.round(ms / 60000); return Math.floor(m / 60) + " h " + m % 60 + " min" }
        function plain(d) { return d ? (d.description || d.name).replace(/^.*(?:Audio Controller|HD Audio|sof-hda-dsp|Generic)\s+(?=\S)/i, "") : "No output" }
        function warm(on) {
            const w = "kwriteconfig6 --notify --file kwinrc --group NightColor --key "
            sh.connectSource(on ? w + "Mode Constant && " + w + "NightTemperature 4300 && " + w + "Active --type bool true" : w + "Active --type bool false")
        }
        Float {}
        Column {
            id: main
            x: 12; y: 10; width: 360; spacing: 14
            visible: !panel.page
            onVisibleChanged: if (visible && root.expanded) back.restart()
            ParallelAnimation { id: back; NumberAnimation { target: main; property: "x"; from: -6; to: 12; duration: 150; easing.type: Easing.OutCubic } NumberAnimation { target: main; property: "opacity"; from: 0; to: 1; duration: 110 } }
            Item {   // battery and quick actions
                width: parent.width; height: 44
                Txt { visible: battery.hasInternalBatteries; x: 4; y: 0; height: 28; text: battery.percent + "%"; font.pixelSize: 22; font.weight: Font.DemiBold; color: !battery.pluggedIn && battery.percent <= 15 ? "#ff8a94" : "#f6efec" }
                Txt { visible: battery.hasInternalBatteries; x: 4; y: 27; height: 17; width: 190; font.pixelSize: 12; color: "#b5a19b"; text: battery.pluggedIn ? (battery.percent >= 99 ? "Fully charged" : "Plugged in") : battery.smoothedRemainingMsec > 0 ? panel.span(battery.smoothedRemainingMsec) + " left" : "On battery" }
                Txt { visible: !battery.hasInternalBatteries; x: 4; height: 44; text: "Control Center"; font.pixelSize: 16; font.weight: Font.DemiBold }
                Row {
                    anchors.right: parent.right; y: 4; spacing: 6
                    Btn { glyph: "camera-photo-symbolic"; hint: "Screenshot"; onTapped: { root.expanded = false; sh.connectSource("sleep 0.4; spectacle -r") } }
                    Btn { glyph: "configure-symbolic"; hint: "System Settings"; onTapped: root.settings("kcm_landingpage") }
                    Btn { glyph: "system-lock-screen-symbolic"; hint: "Lock"; onTapped: { root.expanded = false; session.lock() } }
                    Btn { glyph: "system-shutdown-symbolic"; hint: "Shut down or restart"; onTapped: { root.expanded = false; session.requestLogoutPrompt() } }
                }
            }
            Row {
                spacing: 8
                Wide { width: 176; height: 64; glyph: "network-wireless-symbolic"; title: "Wi-Fi"; note: !net.wirelessEnabled ? "Off" : wifi.wifiSSID || "Not connected"; on: net.wirelessEnabled; onTapped: netHandler.enableWireless(!net.wirelessEnabled); onOpened: panel.page = "Wi-Fi" }
                Wide { readonly property int n: Bluez.Manager.connectedDevices.length; width: 176; height: 64; glyph: "network-bluetooth-symbolic"; title: "Bluetooth"; note: !Bluez.Manager.bluetoothOperational ? "Off" : n === 1 ? Bluez.Manager.connectedDevices[0].name : n ? n + " devices" : "On"; on: Bluez.Manager.bluetoothOperational; onTapped: panel.bluetooth(!Bluez.Manager.bluetoothOperational); onOpened: panel.page = "Bluetooth" }
            }
            Row {
                Tile { title: "Quiet"; hint: "Silence notifications for an hour"; glyph: on ? "notifications-disabled-symbolic" : "notifications-symbolic"; on: panel.quiet; onTapped: { panel.now = new Date(); prefs.notificationsInhibitedUntil = panel.quiet ? undefined : new Date(Date.now() + 3600000); prefs.save() } }
                Tile { title: "Night light"; glyph: "redshift-status-on-symbolic"; tint: "#f5c76b"; enabled: night.available; on: night.enabled && !night.inhibited; onTapped: panel.warm(!night.enabled) }
                Tile { title: "Stay awake"; hint: "Keep the laptop from sleeping"; glyph: "grove-cup-symbolic"; on: awake.isManuallyInhibited; onTapped: on ? awake.uninhibit() : awake.inhibit("Stay awake is on in Control Center") }
                Tile { title: on ? "Mic on" : "Mic off"; hint: "Microphone"; glyph: on ? "microphone-sensitivity-high-symbolic" : "microphone-sensitivity-muted-symbolic"; on: !(root.mic?.muted ?? true); onTapped: if (root.mic) root.mic.muted = !root.mic.muted }
            }
            Rectangle {   // levels
                width: parent.width; height: levels.implicitHeight + 16; radius: 20; color: "#312320"
                Column {
                    id: levels
                    x: 8; y: 8; width: parent.width - 16
                    Repeater {
                        model: light.displays
                        delegate: Level {
                            required property int index
                            required property string displayName
                            required property int brightness
                            required property int maxBrightness
                            width: levels.width; glyph: "brightness-high-symbolic"; name: "Brightness"
                            value: brightness / Math.max(1, maxBrightness)
                            onMoved: v => light.setBrightness(displayName, Math.max(1, Math.round(v * maxBrightness)))
                            onIconTapped: root.settings("kcm_kscreen")
                        }
                    }
                    Level { width: levels.width; glyph: root.soundIcon; dim: root.muted; value: root.level; name: "Volume"; onMoved: v => root.setVolume(v); onIconTapped: if (root.sink) root.sink.muted = !root.sink.muted }
                    MouseArea {   // where the sound goes
                        id: out
                        width: levels.width; height: 34; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: panel.page = "Sound output"
                        activeFocusOnTab: true; Keys.onReturnPressed: panel.page = "Sound output"
                        Accessible.role: Accessible.Button; Accessible.name: "Sound output: " + outName.text
                        Rectangle { anchors.fill: parent; radius: 14; color: out.containsMouse || out.activeFocus ? "#45312c" : "transparent" }
                        K.Icon { roundToIconSize: false; x: 10; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; source: "audio-speakers-symbolic"; isMask: true; color: "#b5a19b" }
                        Txt { id: outName; x: 46; height: parent.height; width: parent.width - 80; text: panel.plain(root.sink); font.pixelSize: 12; color: "#d8c9c4" }
                        K.Icon { roundToIconSize: false; anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14; source: "go-next-symbolic"; isMask: true; color: "#b5a19b" }
                    }
                }
            }
            Rectangle {   // power mode
                id: modes
                readonly property int at: power.profiles.indexOf(panel.mode)
                visible: power.profiles.length > 1
                width: parent.width; height: 44; radius: 22; color: "#312320"
                Rectangle { visible: modes.at >= 0; x: 4 + Math.max(0, modes.at) * width; y: 4; width: (modes.width - 8) / Math.max(1, power.profiles.length); height: 36; radius: 18; color: "#563d37"; Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } } }
                Row {
                    x: 4; y: 4
                    Repeater {
                        model: power.profiles
                        delegate: MouseArea {
                            id: seg
                            required property string modelData
                            readonly property bool sel: panel.mode === modelData
                            readonly property color ink: sel || containsMouse ? "#f6efec" : "#b5a19b"
                            width: (modes.width - 8) / power.profiles.length; height: 36; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: power.setProfile(modelData)
                            Accessible.role: Accessible.RadioButton; Accessible.name: label.text; Accessible.checked: sel
                            Row {
                                anchors.centerIn: parent; spacing: 7
                                K.Icon { roundToIconSize: false; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; source: seg.modelData === "performance" ? "grove-bolt-symbolic" : seg.modelData === "power-saver" ? "grove-leaf-symbolic" : "grove-balance-symbolic"; isMask: true; color: seg.sel ? "#ff9270" : seg.ink }
                                Txt { id: label; anchors.verticalCenter: parent.verticalCenter; text: seg.modelData === "performance" ? "Fast" : seg.modelData === "power-saver" ? "Saver" : "Balanced"; font.pixelSize: 13; font.weight: seg.sel ? Font.DemiBold : Font.Normal; color: seg.ink }
                            }
                        }
                    }
                }
            }
        }
        Item {   // lists load only while they are open
            id: sub
            width: parent.width; height: parent.height; visible: !!panel.page
            onVisibleChanged: if (visible) into.restart()
            ParallelAnimation { id: into; NumberAnimation { target: sub; property: "x"; from: 18; to: 0; duration: 150; easing.type: Easing.OutCubic } NumberAnimation { target: sub; property: "opacity"; from: 0; to: 1; duration: 110 } }
            Btn { x: 8; y: 8; flat: true; glyph: "go-previous-symbolic"; hint: "Back"; onTapped: panel.page = "" }
            Txt { x: 52; y: 8; height: 36; text: panel.page; font.pixelSize: 16; font.weight: Font.DemiBold }
            Btn { anchors.right: parent.right; anchors.rightMargin: 8; y: 8; flat: true; glyph: "configure-symbolic"; hint: "More settings"; onTapped: root.settings(panel.page === "Wi-Fi" ? "kcm_networkmanagement" : panel.page === "Bluetooth" ? "kcm_bluetooth" : "kcm_pulseaudio") }
            Loader {
                x: 8; y: 52; width: 368; height: parent.height - 60
                active: root.expanded && !!panel.page
                sourceComponent: panel.page === "Wi-Fi" ? wifiPage : panel.page === "Bluetooth" ? btPage : outPage
            }
            Component { id: wifiPage; Networks { handler: netHandler } }
            Component { id: btPage; Devices {} }
            Component { id: outPage; Outputs {} }
        }
    }
}
