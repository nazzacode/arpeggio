// frosted card: translucent surface over Hyprland blur (layer rule ^arpeggio:.*$), thin rim
import QtQuick

Rectangle {
    property real tint: Theme.tint // surface α, from setup{ glass }
    radius: 12
    color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, tint)
    border.width: 1
    border.color: Theme.wash(0.10)
    Rectangle { // top highlight
        x: parent.radius; width: parent.width - 2 * parent.radius; height: 1
        color: Qt.rgba(1, 1, 1, 0.16)
    }
}
