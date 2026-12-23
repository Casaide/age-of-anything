// ------------------------------------------------------------------ the controls card (#287)
// Every key on one card, from data/controls.json: the keyboard and mouse, or the pad's when it's in play. Groups run down
// two columns, each row its keys in gold and what they do. The pause menu's Controls opens it (Back, Esc or the pad's B closes);
// the loading screen shows the rows marked "short" in one line. Imported by game.lobster before the pause menu.

class KeyRow:
    keys:string
    what:string
    short:bool

class KeyGroup:
    name:string
    rows:[KeyRow]

var key_groups = []::KeyGroup
var pad_groups = []::KeyGroup

def controls_load():
    if key_groups.length: return
    let d = lib_data("controls.json")
    def groups_of(k:string) -> [KeyGroup]:
        return map(glist(d, k)) g: KeyGroup { gstr(g, "name", ""), map(glist(g, "rows")) r: KeyRow { as_str(r.a[0]), as_str(r.a[1]), r.a.length > 2 } }
    key_groups = groups_of("keys")
    pad_groups = groups_of("pad")

// The loading screen's line: the short rows (the pad's when it was used last, #303), "keys what" apart by dots.
def controls_short(pad:bool) -> string:
    controls_load()
    let parts = []::string
    for(if pad: pad_groups else: key_groups) g:
        for(g.rows) r:
            if r.short: parts.push(r.keys + ": " + r.what)
    return concat_string(parts, "   ·   ")

// The card, centred over the dimmed match. True when it's closed.
def controls_card() -> bool:
    controls_load()
    let ws = float(gl.window_size())
    let shown = if pad_on: pad_groups else: key_groups
    // the groups split into two columns of about the same height
    let rows_of = map(shown) g: g.rows.length + 2
    let total = fold(rows_of, 0) a, n: a + n
    var split = 0
    var run = 0
    for(rows_of) n, i:
        if run < total / 2:
            run += n
            split = i + 1
    let left = max(run, total - run)
    let row_h = 27.0
    let col_w = 540.0
    let key_w = 200.0
    let size0 = float2 { col_w * 2.0 + 72.0, 150.0 + float(left) * row_h + 70.0 }
    let k = min(hud_s(), min(ws.x * 0.96 / size0.x, ws.y * 0.94 / size0.y))
    ui_fill(float2_0, ws, float4 { 0.0, 0.0, 0.0, 0.5 })
    let size = size0 * k
    let at = ws / 2.0 - size / 2.0
    ui_box(at, size, 1, ui_look.face, true)
    tb_icon_wide("crest_" + hud_crest, float2 { at.x + size.x / 2.0, at.y + 2.0 * k }, 34.0 * k)
    ui_text_c(ws.x / 2.0, at.y + 30.0 * k, "Controls", int(40.0 * k), ui_look.title, 2, 2.0 * k)
    ui_text_c(ws.x / 2.0, at.y + 94.0 * k, if pad_on: "On the pad. The mouse or keys switch to theirs." else: "Keyboard and mouse. A pad switches to its own.", int(16.0 * k), ui_look.dim, 0, 0.0)
    let gold = float4 { 0.96, 0.84, 0.48, 1.0 }
    for(2) c:
        let x = at.x + (36.0 + float(c) * col_w) * k
        var y = at.y + 136.0 * k
        for(shown) g, i:
            if (i < split) == (c == 0):
                ui_text_f(float2 { x, y }, g.name, int(19.0 * k), ui_look.title, 1, 1.0 * k)
                y += row_h * 1.15 * k
                for(g.rows) r:
                    let fs = int(16.0 * k)
                    ui_text_f(float2 { x + 8.0 * k, y }, r.keys, fs, gold, 1, 0.0)
                    ui_text(float2 { x + key_w * k, y }, r.what, fs, ui_look.text)
                    y += row_h * k
                y += row_h * 0.85 * k
    let bw = 260.0 * k
    let bh = 46.0 * k
    let bat = float2 { ws.x / 2.0 - bw / 2.0, at.y + size.y - bh - 20.0 * k }
    let back = ui_button(bat, float2 { bw, bh }, "", false)
    let fs = int(19.0 * k)
    ui_text_f(float2 { bat.x + (bw - ui_text_wf("Back", fs, 1)) / 2.0, bat.y + (bh - float(fs)) / 2.0 - 2.0 * k }, "Back", fs, ui_look.text, 1, 1.0 * k)
    ui_flush()
    return back or gl.button("controller_b") == 1  // (Esc is the match loop's: it closes the card first)
