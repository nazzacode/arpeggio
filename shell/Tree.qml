pragma Singleton
// tree.json (written by init.lua on every Hyprland reload): { theme?, delay, tree: [{ k, d, p, chord?, alias?, sticky?, kids? }] }
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string file: (Quickshell.env("ARPEGGIO_STATE") || (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/arpeggio") + "/tree.json"
    property var data: ({ delay: 500, tree: [] })
    readonly property int delay: data.delay
    readonly property var root_: ({ d: "leader", kids: data.tree })

    // the first leader key as caps: "SUPER + space" → [Super] [␣]
    readonly property var leader: (data.leader ?? "SUPER + space").split("+").map(s => s.trim()).map((s, i, a) => ({
        text: i < a.length - 1 ? s.slice(0, 1) + s.slice(1).toLowerCase() : s.toLowerCase() === "space" ? "␣" : s, dim: i < a.length - 1 }))

    // "M-S-x" → "Super+Shift+X", for people who don't read Emacs
    function plain(chord) {
        const m = (chord ?? "").match(/^((?:[MSCA]-)*)(.+)$/), names = { M: "Super", S: "Shift", C: "Ctrl", A: "Alt" },
            keys = { RET: "Return", ESC: "Esc", TAB: "Tab", SPC: "Space", BS: "Backspace" };
        return m ? [...m[1].split("-").filter(Boolean).map(x => names[x]), /^[a-z]$/.test(m[2]) ? m[2].toUpperCase() : keys[m[2]] ?? m[2]].join("+") : "";
    }

    function at(path) {
        let n = root_;
        for (const k of path) { n = (n.kids ?? []).find(x => x.k === k); if (!n) return null; }
        return n;
    }
    function trail(path) { return path.map((_, i) => at(path.slice(0, i + 1))?.d ?? "?"); }

    // alphabetical, Emacs-ish: named keys, then punctuation, then a A b B …
    function rank(k) {
        const named = ["space", "Return", "Tab"];
        if (named.includes(k)) return "0" + named.indexOf(k);
        if (/^[a-z]$/i.test(k)) return "2" + k.toLowerCase() + (k === k.toUpperCase() ? "1" : "0");
        return "1" + k;
    }
    function sorted(kids) { return [...(kids ?? [])].sort((a, b) => rank(a.k) < rank(b.k) ? -1 : 1); }

    readonly property var leaves: {
        const out = [];
        const walk = (ns, names) => ns.forEach(n => n.kids ? walk(n.kids, [...names, n.d])
            : out.push({ n, hay: [n.d, n.alias ?? "", ...names, n.chord ?? "", n.p.split("/").join(" ")].join(" ").toLowerCase() }));
        walk(data.tree, []);
        return out;
    }
    function find(q) {
        const ts = q.toLowerCase().split(/\s+/).filter(Boolean);
        if (!ts.length) return [];
        return leaves.filter(x => ts.every(t => x.hay.includes(t)))
            .sort((a, b) => b.n.d.toLowerCase().startsWith(ts[0]) - a.n.d.toLowerCase().startsWith(ts[0]))
            .slice(0, 16).map(x => x.n);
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
            try { root.data = JSON.parse(text()); } catch (e) { console.warn("arpeggio: bad tree.json", e); }
        }
    }
}
