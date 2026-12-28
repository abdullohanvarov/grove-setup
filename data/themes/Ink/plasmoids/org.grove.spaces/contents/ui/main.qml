import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.private.pager 2.0
PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    toolTipMainText: "Workspaces"
    toolTipSubText: "Click or scroll to switch"
    PagerModel { id: pages; enabled: true; screenGeometry: Plasmoid.containment.screenGeometry; pagerType: PagerModel.VirtualDesktops }
    fullRepresentation: MouseArea {
        Layout.minimumWidth: row.width + 8; Layout.preferredWidth: row.width + 8; Layout.maximumWidth: row.width + 8
        onWheel: e => { const n = pages.count, d = e.angleDelta.y; if (n && d) pages.changePage((pages.currentPage + n + (d > 0 ? -1 : 1)) % n) }
        Row {
            id: row
            anchors.centerIn: parent
            Repeater {
                model: pages
                delegate: MouseArea {
                    id: pip
                    required property int index
                    readonly property bool current: pages.currentPage === index
                    Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    width: current ? 32 : 18; height: 28; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    Accessible.role: Accessible.Button; Accessible.name: "Workspace " + (index + 1)
                    onClicked: pages.changePage(index)
                    Rectangle { anchors.centerIn: parent; width: parent.width - 11; height: 7; radius: 3.5; color: pip.current ? "#ead9b5" : pip.containsMouse ? "#a8a49d" : "#656360" }
                }
            }
        }
    }
}
