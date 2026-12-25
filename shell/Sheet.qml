// key sheet. First view = the grammar (SheetOverview); Tab = keyboard (SheetBoard); typing = filter (SheetFind).
// Hold Shift / Ctrl → that role lights up. Keyboard is exclusive only while open.
// Close: Esc (clears a filter first) · the sheet's own shortcut · click outside · workspace switch · leader
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: w
    property bool open: false
    property string query: ""
    property bool board: false
    property string held: ""  // layer under the held modifier
    property string hover: "" // layer under the mouse
    readonly property string role: held || hover
    signal dismiss()

    onOpenChanged: { query = ""; board = false; held = ""; hover = ""; }

    visible: open
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "arpeggio:sheet"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // one unit for every size: grows with the screen, always fits it
    readonly property real u: Math.max(0.7, Math.min(1.5, width / 1300, height / 850))

    MouseArea { anchors.fill: parent; onClicked: w.dismiss() }

    Item {
        anchors.fill: parent
        focus: w.open
        Keys.onPressed: ev => {
            const k = ev.key, ctrl = ev.modifiers & Qt.ControlModifier;
            ev.accepted = true;
            if (k === Qt.Key_Shift) w.held = "M-S";
            else if (k === Qt.Key_Control) w.held = "M-C";
            else if (k === Qt.Key_Escape) { if (w.query) w.query = ""; else w.dismiss(); }
            else if (k === Qt.Key_Tab || k === Qt.Key_Backtab) { w.query = ""; w.board = !w.board && !KeyData.sparse; }
            else if (k === Qt.Key_Backspace) w.query = ctrl ? "" : w.query.slice(0, -1);
            else if (ctrl && k === Qt.Key_U) w.query = "";
            else if (!ctrl && !(ev.modifiers & Qt.MetaModifier) && /^[^\x00-\x1f\x7f]$/.test(ev.text) && (w.query || ev.text !== " ")) w.query += ev.text;
        }
        Keys.onReleased: ev => {
            if (ev.key === Qt.Key_Shift) w.held = ev.modifiers & Qt.ControlModifier ? "M-C" : "";
            else if (ev.key === Qt.Key_Control) w.held = ev.modifiers & Qt.ShiftModifier ? "M-S" : "";
        }
    }

    Glass {
        id: card
        tint: Math.max(0.88, Theme.tint)
        anchors.centerIn: parent
        width: 1180 * w.u
        height: body.y + body.height + foot.height + 34 * w.u
        MouseArea { anchors.fill: parent } // eat clicks: only outside closes

        Item {
            id: body // every view shares the overview's box, so nothing jumps
            x: 36 * w.u; y: 30 * w.u
            width: card.width - 2 * x
            height: over.height
            SheetOverview {
                id: over
                width: parent.width
                visible: !w.query && !w.board
                u: w.u; role: w.role
                onHovered: l => w.hover = l
            }
            SheetBoard {
                width: parent.width
                anchors.verticalCenter: parent.verticalCenter
                visible: !w.query && w.board
                u: w.u; role: w.held; room: parent.height
            }
            SheetFind { anchors.fill: parent; visible: !!w.query; u: w.u; query: w.query }
        }

        Item {
            id: foot
            x: body.x; width: body.width; height: 30 * w.u
            anchors { bottom: parent.bottom; bottomMargin: 12 * w.u }
            component Hint: Text {
                anchors.verticalCenter: parent.verticalCenter
                font { family: Theme.ui; pixelSize: Math.round(13 * w.u) }
                color: Theme.soft
            }
            Hint {
                visible: !w.query
                text: "type to filter"
            }
            Hint {
                visible: !w.query && !!KeyData.rescue
                anchors.horizontalCenter: parent.horizontalCenter
                text: KeyData.rescue ? KeyData.rescue.label + "   " + KeyData.rescue.keys.replace("C-A-Backspace", "Ctrl + Alt + ⌫") : ""
            }
            Row {
                visible: !!w.query
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Text { text: w.query; font { family: Theme.mono; pixelSize: Math.round(16 * w.u); weight: Font.Medium } color: Theme.fg }
                Rectangle { width: 2; height: 18 * w.u; anchors.verticalCenter: parent.verticalCenter; color: Theme.accent }
            }
            Hint {
                anchors.right: parent.right
                text: w.query ? "esc clear" : (KeyData.sparse ? "" : (w.board ? "tab list" : "tab keyboard") + "   ·   ") + (KeyData.nouns.length ? "hold shift or ctrl   ·   " : "") + "esc close"
            }
        }
    }
}
