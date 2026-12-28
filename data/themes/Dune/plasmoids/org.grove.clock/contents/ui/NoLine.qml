import QtQuick
Item {   // put inside a panel button: drops the theme's line under it, the button already shows it is open
    Component.onCompleted: Qt.callLater(() => { let p = parent; while (p) { if (p.expandedFeedback) { p.expandedFeedback.scale = 0; return } p = p.parent } })
}
