pragma Singleton
// keys.json (written by init.lua on every Hyprland reload) → what the key sheet draws
// unit = { layer, keys: [xkb], label, tier, group } · one key, or a family that acts as one (hjkl, 0–b, [ ] …)
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string file: (Quickshell.env("ARPEGGIO_STATE") || (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/arpeggio") + "/keys.json"
    property var data: ({ kb: "us", rows: [] })

    // the grammar, if the binds follow one: modifier = role. "M" go · "M-S" move · "M-C" rearrange
    readonly property var layers: [
        { id: "M", verb: "go", mods: ["Super"] },
        { id: "M-S", verb: "move", mods: ["Super", "Shift"] },
        { id: "M-C", verb: "rearrange", mods: ["Super", "Ctrl"] }
    ]
    readonly property var families: ["h j k l", "bracketleft bracketright", "0 1 2 3 4 5 6 7 8 9 a b", "comma period",
        "minus equal", "Left Down Up Right", "Prior Next"]
    readonly property var glyphs: ({
        Return: "⏎", space: "␣", Tab: "⇥", Escape: "esc", BackSpace: "⌫", minus: "-", equal: "=", comma: ",", period: ".",
        grave: "`", apostrophe: "'", semicolon: ";", slash: "/", backslash: "\\", bracketleft: "[", bracketright: "]",
        numbersign: "#", Left: "←", Down: "↓", Up: "↑", Right: "→", Prior: "PgUp", Next: "PgDn"
    })
    function flat(xs) { return [].concat(...xs); } // Qt's JS has no flat / flatMap
    function glyph(k) { return glyphs[k] ?? k; }

    // untagged rows carry a long desc: keep its first clause. "Zen: …" (capital) = app scope, stays
    function brief(s) {
        return s.replace(/\s*\([^)]*\)/g, "").split(" · ")[0].replace(/^([a-z][^:]*):.*$/, "$1")
            .replace(/ left·up.*$/, "").trim();
    }

    // what desc adds beyond the label
    function rest(desc, label) { return desc.startsWith(label) ? desc.slice(label.length).replace(/^[\s·:]+/, "").replace(/^\((.*)\)$/, "$1") : desc; }

    function unitsOf(r) {
        const by = {};
        for (const b of r.binds) (by[b.mods] = by[b.mods] ?? []).push(b);
        const text = r.tier === 1 ? r.label : brief(r.desc), parts = text.split(" / ");
        const mine = Object.keys(by);
        const each = (b, alone) => alone ? text
            : b.label !== r.desc && b.label !== r.label ? b.label
            : parts.length === r.binds.length ? parts[r.binds.indexOf(b)] : text;
        return flat(mine.map(layer => {
            const bs = by[layer], keys = bs.map(b => b.key), whole = bs.length === 1 || families.includes(keys.join(" "));
            const unit = (keys, label) => ({ layer, keys, label, tier: r.tier, group: r.group });
            return whole ? [unit(keys, each(bs[0], mine.length === 1 || bs.length > 1))] : bs.map(b => unit([b.key], each(b, false)));
        }));
    }
    readonly property var units: flat(data.rows.map(unitsOf))

    // nouns: families whose core meaning repeats across roles → [{ noun, keys, cells: [label|""] }]
    readonly property var nouns: families.slice(0, 4).map(f => {
        const us = units.filter(u => u.keys.join(" ") === f);
        const g = us[0]?.group ?? "", noun = g.slice(0, 1).toUpperCase() + g.slice(1);
        return { noun, keys: f.split(" "), cells: layers.map(l => {
            const t = us.find(u => u.layer === l.id)?.label ?? "", one = noun.toLowerCase().replace(/s$/, "");
            return t && t === one ? "go to" : t.replace(new RegExp("( to)? " + one + "$"), ""); // the row already names it
        }) };
    }).filter(n => n.cells.filter(Boolean).length > 1) // one role = no pattern to show, it stays a single

    // everything else worth a first look, by group
    readonly property var singles: {
        const seen = nouns.map(n => n.keys.join(" ")), out = {};
        for (const u of units)
            if (u.tier === 1 && u.keys[0] !== "space" && /^M(-[SCA])*$/.test(u.layer) && !seen.includes(u.keys.join(" "))) (out[u.group] = out[u.group] ?? []).push(u);
        return out;
    }
    // few direct shortcuts → the leader menus are what there is to learn: show those instead
    readonly property bool sparse: !nouns.length && flat(Object.values(singles)).length < 16
    readonly property var menus: {
        const cap = s => s.slice(0, 1).toUpperCase() + s.slice(1), keys = p => p.split("/").map(k => ({ text: glyph(k), dim: false }));
        const top = Tree.sorted(Tree.data.tree), row = n => ({ caps: keys(n.p), label: n.kids ? n.d + " …" : n.d, chord: n.chord ?? "" });
        const loose = top.filter(n => !n.kids);
        return [...top.filter(n => n.kids).map(n => ({ name: cap(n.d), rows: Tree.sorted(n.kids).map(row) })),
            ...(loose.length ? [{ name: "One key", rows: loose.map(row) }] : [])];
    }
    // groups → 4 columns of about the same height, in order. size = rows + 2 for the heading
    function balance(gs, size) {
        const goal = gs.reduce((n, g) => n + size(g), 0) / 4, out = [[], [], [], []];
        let i = 0, h = 0;
        for (const g of gs) {
            const s = size(g);
            if (out[i].length && i < 3 && h + s / 2 > goal) { i++; h = 0; }
            out[i].push(g); h += s;
        }
        return out;
    }
    readonly property var rescue: data.rows.find(r => r.cat === "rescue")

    // chord as caps: [{ text, dim }] · sup = spell out Super (the first view says it once instead)
    readonly property var modCaps: ({ M: "Super", S: "⇧", C: "Ctrl", A: "Alt" })
    function caps(mods, keys, sup) {
        const ks = keys.map(glyph), text = keys.length > 4 ? ks[0] + " – " + ks[ks.length - 1] : ks.join(keys.length > 2 ? "" : " ");
        return [...mods.split("-").filter(m => m && (sup || m !== "M")).map(m => ({ text: modCaps[m], dim: true })), { text, dim: false }];
    }
    function rowCaps(r) { // media / mouse / display-only rows have no useful key names → their own label
        if (!r.binds.length || r.binds.some(b => /^(XF86|mouse)/.test(b.key)))
            return [{ text: r.keys.replace(/\bM(?=-|$)/g, "Super").replace(/\bC-A-/, "Ctrl-Alt-"), dim: false }];
        const by = {};
        for (const b of r.binds) (by[b.mods] = by[b.mods] ?? []).push(b.key);
        return flat(Object.keys(by).map((m, i) => [...(i ? [{ text: "", dim: true }] : []), ...caps(m, by[m], true)]));
    }

    // keyboard view: layer → key → { label, tier }
    readonly property var board: {
        const out = {};
        for (const r of data.rows) for (const b of r.binds) {
            const hex = families[2].split(" ").includes(b.key) && r.binds.length === 12;
            const parts = brief(r.desc).split(" / ");
            const label = hex ? (b.mods === "M" ? "ws " : "send ") + b.key
                : b.label !== r.desc ? b.label
                : parts.length === r.binds.length ? parts[r.binds.indexOf(b)] : brief(r.desc);
            (out[b.mods] = out[b.mods] ?? {})[b.key] = { label, tier: r.tier };
        }
        return out;
    }

    // filter: every word must match · binds first, then leader entries no chord already covers
    readonly property var modWords: ({ M: "super", S: "shift", C: "ctrl control", A: "alt" })
    readonly property var pool: [
        ...data.rows.map(r => ({
            caps: rowCaps(r), label: r.tier === 1 ? r.label : brief(r.desc), tier: r.tier,
            note: rest(r.desc, r.tier === 1 ? r.label : brief(r.desc)),
            keys: r.binds.map(b => glyph(b.key).toLowerCase()),
            hay: [r.keys, r.label, r.desc, r.group, ...r.binds.map(b => b.label),
                ...(r.binds[0]?.mods ?? "").split("-").map(m => modWords[m] ?? "")].join(" ").toLowerCase()
        })),
        ...Tree.leaves.filter(l => !l.n.chord).map(l => ({
            caps: [{ text: "␣", dim: true }, ...l.n.p.split("/").map(k => ({ text: glyph(k), dim: false }))], label: l.n.d,
            note: Tree.trail(l.n.p.split("/").slice(0, -1)).join(" › "), tier: 3, keys: [], hay: l.hay
        }))
    ]
    function find(q) {
        const ts = q.toLowerCase().split(/\s+/).filter(Boolean);
        const score = x => (x.keys.includes(ts[0]) && ts.length === 1 && ts[0].length === 1 ? 8 : 0)
            + (x.label.toLowerCase().startsWith(ts[0]) ? 4 : x.label.toLowerCase().includes(ts[0]) ? 2 : 0) - x.tier / 4;
        return pool.filter(x => ts.every(t => x.hay.includes(t))).map((x, i) => ({ x, i, s: score(x) }))
            .sort((a, b) => b.s - a.s || a.i - b.i).map(o => o.x);
    }

    // missing at start (fresh state dir, rename) → inotify has nothing to watch; poll until it appears
    Timer { id: retry; interval: 2000; onTriggered: view.reload() }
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
