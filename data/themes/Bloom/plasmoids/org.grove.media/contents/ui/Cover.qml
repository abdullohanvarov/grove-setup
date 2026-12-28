import QtQuick
import org.kde.kirigami as K
Rectangle {   // art decoded only as large as it is drawn
    id: c
    property string art
    property string icon
    radius: width * .24; color: "#5a3c5a"
    K.Icon { roundToIconSize: false; visible: img.status !== Image.Ready; anchors.centerIn: parent; width: c.width * .62; height: width; source: c.icon || "emblem-music-symbolic"; isMask: !c.icon; color: "#f5a3c3" }
    K.ShadowedImage { id: img; anchors.fill: parent; radius: c.radius; color: "transparent"; asynchronous: true; sourceSize: Qt.size(c.width * 2, c.width * 2); fillMode: Image.PreserveAspectCrop; source: c.art }
}
