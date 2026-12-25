// first look: the grammar (noun × role) on top, single keys by group below. A part with nothing to show is left out;
// few shortcuts at all → the leader menus (SheetMenus)
import QtQuick

Column {
    id: o
    property real u: 1
    property string role: "" // held or hovered role; "" = all lit
    signal hovered(string layer)
    readonly property real nounW: width / 4
    readonly property real roleW: width / 4 // same four columns as the groups below
    readonly property var columns: {
        const s = KeyData.singles, gs = Object.keys(s).map(g => ({ name: g.slice(0, 1).toUpperCase() + g.slice(1), units: s[g] }));
        return KeyData.balance([...gs, { name: "Leader", units: null }], g => g.units ? g.units.length + 2 : 5);
    }
    function lit(l) { return !role || role === l; }
    spacing: 0

    SheetMenus { visible: KeyData.sparse; width: parent.width; u: o.u }

    // roles
    Row {
        visible: KeyData.nouns.length > 0
        Text {
            width: o.nounW; topPadding: 33 * o.u
            text: "Every key here is held with Super"
            font { family: Theme.ui; pixelSize: Math.round(13 * o.u) }
            color: Theme.soft
        }
        Repeater {
            model: KeyData.layers
            Item {
                id: head
                required property var modelData
                width: o.roleW; height: 66 * o.u
                opacity: o.lit(modelData.id) ? 1 : 0.35
                HoverHandler { onHoveredChanged: o.hovered(hovered ? head.modelData.id : "") }
                Text {
                    id: verb
                    text: head.modelData.verb
                    font { family: Theme.ui; pixelSize: Math.round(25 * o.u); weight: Font.DemiBold; letterSpacing: -0.4 }
                    color: o.role === head.modelData.id ? Theme.accent : Theme.fg
                }
                Text {
                    anchors { top: verb.bottom; topMargin: 2 * o.u }
                    text: head.modelData.mods.join(" + ")
                    font { family: Theme.ui; pixelSize: Math.round(13 * o.u) }
                    color: Theme.soft
                }
            }
        }
    }

    // nouns
    Repeater {
        model: KeyData.nouns
        Item {
            id: noun
            required property var modelData
            required property int index
            width: o.width; height: 40 * o.u
            Rectangle { width: parent.width; height: 1; color: Theme.wash(0.08) }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: noun.modelData.noun
                font { family: Theme.ui; pixelSize: Math.round(15 * o.u) }
                color: Theme.soft
            }
            Row {
                x: 122 * o.u
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4 * o.u
                readonly property var ks: noun.modelData.keys
                Repeater {
                    model: parent.ks.length > 4 ? [parent.ks[0], "–", parent.ks[parent.ks.length - 1]] : parent.ks
                    Cap { required property string modelData; u: o.u; text: KeyData.glyph(modelData); color: modelData === "–" ? "transparent" : Theme.wash(0.09) }
                }
            }
            Repeater {
                model: noun.modelData.cells
                Text {
                    required property string modelData
                    required property int index
                    x: o.nounW + index * o.roleW
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData || "·"
                    font { family: Theme.ui; pixelSize: Math.round(16 * o.u) }
                    color: modelData ? Theme.fg : Theme.dim
                    opacity: o.lit(KeyData.layers[index].id) ? 1 : 0.35
                }
            }
        }
    }

    Rectangle { visible: KeyData.nouns.length > 0; width: o.width; height: 1; color: Theme.wash(0.08) }
    Item { visible: KeyData.nouns.length > 0; width: 1; height: 22 * o.u }
    Text {
        visible: !KeyData.nouns.length && !KeyData.sparse
        text: "Hold Super, then"
        bottomPadding: 18 * o.u
        font { family: Theme.ui; pixelSize: Math.round(25 * o.u); weight: Font.DemiBold; letterSpacing: -0.4 }
        color: Theme.fg
    }

    // singles
    Row {
        visible: !KeyData.sparse
        Repeater {
            model: o.columns
            Column {
                id: column
                required property var modelData
                required property int index
                width: o.width / 4
                spacing: 18 * o.u
                Repeater {
                    model: column.modelData
                    Column {
                        id: grp
                        required property var modelData
                        spacing: 3 * o.u
                        Text {
                            text: grp.modelData.name
                            bottomPadding: 4 * o.u
                            font { family: Theme.ui; pixelSize: Math.round(13 * o.u) }
                            color: Theme.soft
                        }
                        Repeater {
                            model: grp.modelData.units ?? []
                            Row {
                                id: unit
                                required property var modelData
                                spacing: 10 * o.u
                                opacity: o.lit(modelData.layer) ? 1 : 0.35
                                Chord { width: Math.max(78 * o.u, implicitWidth); u: o.u; caps: KeyData.caps(unit.modelData.layer, unit.modelData.keys, false) }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: unit.modelData.label
                                    font { family: Theme.ui; pixelSize: Math.round(15 * o.u) }
                                    color: Theme.fg
                                }
                            }
                        }
                        Column { // the door to everything the sheet leaves out
                            visible: !grp.modelData.units
                            opacity: o.lit("M") ? 1 : 0.35
                            Row {
                                spacing: 10 * o.u
                                Chord { width: Math.max(78 * o.u, implicitWidth); u: o.u; caps: Tree.leader }
                                Text {
                                    topPadding: 3 * o.u
                                    text: "everything else"
                                    font { family: Theme.ui; pixelSize: Math.round(15 * o.u) }
                                    color: Theme.fg
                                }
                            }
                            Text {
                                width: o.width / 4 - 12 * o.u
                                topPadding: 6 * o.u
                                text: Tree.sorted(Tree.data.tree).filter(n => n.kids).map(n => n.d).join(", ")
                                wrapMode: Text.WordWrap; lineHeight: 1.2
                                font { family: Theme.ui; pixelSize: Math.round(13 * o.u) }
                                color: Theme.soft
                            }
                        }
                    }
                }
            }
        }
    }
}
