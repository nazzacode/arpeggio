// (sed 1d shell/ink.js; cat tests/ink_test.js) | node - · or qjs. Every text colour ≥ 4.5:1 at every glass level, over black and white
const hex = h => ({ r: parseInt(h.slice(1, 3), 16) / 255, g: parseInt(h.slice(3, 5), 16) / 255, b: parseInt(h.slice(5, 7), 16) / 255 });
let n = 0;
const ok = (x, msg) => { n++; if (!x) throw new Error(msg); };
const palettes = { // base, then text: default, a dark and a light desktop theme, mid-grey hints on purpose
    standard: ["#101418", "#e0e2e8", "#c2c7cf", "#8c9199", "#42a5f5", "#f2b8b5"],
    dark: ["#1c1c1e", "#d4d6db", "#a9adb5", "#6f737b", "#8fb1d9", "#e09080"],
    light: ["#f5f5f7", "#1d1d1f", "#55585f", "#9a9da5", "#4a76a8", "#c0504f"],
};
for (const [name, [base, fg, ...rest]] of Object.entries(palettes))
    for (const glass of [0, 0.18, 0.5, 0.8, 1]) {
        const gs = grounds(hex(base), tint(glass), hex(fg));
        for (const c of [fg, ...rest]) ok(worst(legible(hex(c), gs), gs) >= FLOOR, `${name} ${c} at glass ${glass}`);
    }
ok(tint(1) === 1, "1 is solid"); ok(tint(0) < tint(0.5), "clearer is clearer");
ok(tint(undefined) === tint(0.5) && tint(9) === 1 && tint(-1) === tint(0), "odd values");
const solid = grounds(hex("#101418"), 1, hex("#e0e2e8")), same = legible(hex("#e0e2e8"), solid);
ok(Math.abs(same.r - hex("#e0e2e8").r) < 1e-9, "a colour that already reads is left alone");
ok(Math.abs(ratio(BLACK, WHITE) - 21) < 1e-9, "ratio");
console.log(n + " checks ok");
