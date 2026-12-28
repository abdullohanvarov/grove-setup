import QtQuick
Item {   // put inside a popup: gives it a gap to the panel and screen edge, and all four round corners
    readonly property var win: Window.window
    onWinChanged: if (win && "removeBorderStrategy" in win) { win.removeBorderStrategy = 0; win.margin = 8 }
}
