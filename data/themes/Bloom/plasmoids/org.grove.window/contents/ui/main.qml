import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.taskmanager as TM
// Name of the app in front, like the first item of a Mac menu bar.
PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    property string app: ""
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    function read() {
        const t = tasks.activeTask
        app = t.valid ? String(tasks.data(t, TM.AbstractTasksModel.AppName) || "") : ""
    }
    TM.TasksModel {
        id: tasks
        groupMode: TM.TasksModel.GroupDisabled
        onActiveTaskChanged: root.read()
        Component.onCompleted: root.read()
    }
    fullRepresentation: Item {
        Layout.minimumWidth: label.width + 16; Layout.preferredWidth: label.width + 16; Layout.maximumWidth: label.width + 16
        Text {
            id: label
            x: 8; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 260)
            text: root.app || "Desktop"; textFormat: Text.PlainText; elide: Text.ElideRight
            font.family: "Noto Sans"; font.pixelSize: 13; font.weight: Font.DemiBold; color: "#f5eef4"
        }
    }
}
