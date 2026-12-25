pragma Singleton
// keys.json (written by init.lua on every Hyprland reload) → sheet groups, file order
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string file: (Quickshell.env("ARPEGGIO_STATE") || (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/arpeggio") + "/keys.json"
    property var data: ({ kb: "us", rows: [] })

    // [{ name, rows: [{ keys, label, tier }] }] · first-seen group order
    readonly property var groups: {
        const by = {}, out = [];
        for (const r of data.rows) {
            let g = by[r.group];
            if (!g) { g = by[r.group] = { name: r.group, rows: [] }; out.push(g); }
            g.rows.push(r);
        }
        return out;
    }

    // missing at start (fresh state dir) → inotify has nothing to watch; poll until it appears
    Timer { id: retry; interval: 1000; onTriggered: view.reload() }
    FileView {
        id: view
        path: root.file
        watchChanges: true
        onFileChanged: reload()
        onLoadFailed: retry.restart()
        onLoaded: {
            try { root.data = JSON.parse(text()); } catch (e) { console.warn("arpeggio: bad keys.json", e); }
        }
    }
}
