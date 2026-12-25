// first look while direct shortcuts are few: every leader menu, one level deep, in the order you type it
import QtQuick

Column {
    id: m
    property real u: 1
    spacing: 24 * u
    Row {
        spacing: 12 * m.u
        Text {
            id: press
            text: "Press"
            font { family: Theme.ui; pixelSize: Math.round(25 * m.u); weight: Font.DemiBold; letterSpacing: -0.4 }
            color: Theme.fg
        }
        Chord { anchors.verticalCenter: press.verticalCenter; u: 1.15 * m.u; caps: Tree.leader }
        Text {
            text: "then"
            font: press.font
            color: Theme.fg
        }
    }
    Row {
        Repeater {
            model: KeyData.balance(KeyData.menus, g => g.rows.length + 2)
            Column {
                id: col
                required property var modelData
                width: m.width / 4
                spacing: 18 * m.u
                Repeater {
                    model: col.modelData
                    Column {
                        id: grp
                        required property var modelData
                        spacing: 3 * m.u
                        Text {
                            text: grp.modelData.name
                            bottomPadding: 4 * m.u
                            font { family: Theme.ui; pixelSize: Math.round(13 * m.u) }
                            color: Theme.soft
                        }
                        Repeater {
                            model: grp.modelData.rows
                            Row {
                                id: row
                                required property var modelData
                                spacing: 10 * m.u
                                Chord { width: Math.max(78 * m.u, implicitWidth); u: m.u; caps: row.modelData.caps }
                                Text {
                                    id: label
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: row.modelData.label
                                    font { family: Theme.ui; pixelSize: Math.round(15 * m.u) }
                                    color: Theme.fg
                                }
                                Text { // also has a direct shortcut
                                    anchors.baseline: label.baseline
                                    text: Tree.plain(row.modelData.chord)
                                    font { family: Theme.mono; pixelSize: Math.round(12 * m.u) }
                                    color: Theme.soft
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
