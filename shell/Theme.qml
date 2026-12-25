pragma Singleton
// colours: setup{ theme = { accent = "#…", … } } → DankMaterialShell's theme if installed (followed live) → defaults
import QtQuick
import Quickshell
import Quickshell.Io
import "ink.js" as Ink

Singleton {
    id: root
    property var c: ({})
    property string mode: ""
    readonly property var own: Tree.data.theme ?? ({})
    // text colours are nudged until they read on the card over anything: ink.js
    readonly property real tint: Ink.tint(Tree.data.glass ?? 0.5) // setup{ glass = 0 … 1 }
    readonly property var grounds: Ink.grounds(base, tint, rawFg)
    function read(c) { const x = Ink.legible(c, grounds); return Qt.rgba(x.r, x.g, x.b, 1); }
    readonly property color rawFg: own.fg ?? c.on_surface ?? "#e0e2e8"
    readonly property color rawAccent: own.accent ?? c.primary ?? "#42a5f5"
    readonly property color rawFg2: own.fg2 ?? c.on_surface_variant ?? "#c2c7cf"
    readonly property color rawDim: own.dim ?? c.outline ?? "#8c9199"
    readonly property color rawBad: own.bad ?? c.error ?? "#f2b8b5"
    readonly property color accent: read(rawAccent)
    readonly property color base: own.base ?? c.surface_container ?? "#101418"
    readonly property color fg: read(rawFg)
    readonly property color fg2: read(rawFg2)
    readonly property color dim: read(rawDim)
    readonly property color edge: own.edge ?? c.outline_variant ?? "#42474e"
    readonly property color bad: read(rawBad)
    readonly property string mono: own.mono ?? "JetBrainsMono Nerd Font"
    readonly property string ui: own.ui ?? "Inter"
    readonly property color soft: Qt.tint(fg2, Qt.rgba(fg.r, fg.g, fg.b, 0.5)) // second voice on text-heavy cards
    function wash(a) { return Qt.rgba(fg.r, fg.g, fg.b, a); } // neutral fill, right in light and dark
    readonly property int size: own.size ?? 15

    FileView {
        path: Quickshell.env("HOME") + "/.cache/DankMaterialShell/dms-colors.json"
        watchChanges: true
        printErrors: false // no DMS = fine
        onFileChanged: reload()
        onLoaded: {
            try {
                const j = JSON.parse(text());
                root.mode = j.mode;
                root.c = j.colors[j.mode] ?? j.colors.dark;
            } catch (e) { console.warn("arpeggio: bad dms-colors.json", e); }
        }
    }
}
