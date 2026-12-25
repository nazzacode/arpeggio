// keycap: quiet fill, mono glyph. dim = a modifier, not the key itself
import QtQuick

Rectangle {
    id: cap
    property string text
    property bool dim: false
    property real u: 1
    implicitWidth: Math.max(implicitHeight, t.implicitWidth + 12 * u)
    implicitHeight: Math.round(24 * u)
    radius: 5 * u
    color: Theme.wash(dim ? 0.04 : 0.09)
    Text {
        id: t
        anchors.centerIn: parent
        text: cap.text
        font { family: Theme.mono; pixelSize: Math.round(14 * cap.u); weight: Font.Medium }
        color: cap.dim ? Theme.soft : Theme.fg
    }
}
