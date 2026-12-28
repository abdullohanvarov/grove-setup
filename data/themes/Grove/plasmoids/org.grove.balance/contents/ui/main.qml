import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
// Empty space left of the clock, as wide as the media player on its right, so the time stays in the middle.
PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    readonly property Item strip: { let c = root.parent; while (c && !(c instanceof GridLayout)) c = c.parent; return c }
    readonly property Item twin: {
        if (strip) for (const c of strip.children) if (c.applet?.plasmoid?.pluginName === "org.grove.media") return c
        return null
    }
    readonly property real w: twin && twin.applet.shown ? twin.Layout.preferredWidth : 0
    Plasmoid.status: w > 0 ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.HiddenStatus
    fullRepresentation: Item { Layout.minimumWidth: root.w; Layout.preferredWidth: root.w; Layout.maximumWidth: root.w }
}
