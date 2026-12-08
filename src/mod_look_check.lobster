// A mod's building looks (#259): a building's own look from data loads with its mod, is in the mod's signature and its
// bakes' key, stands on the ground inside its footprint, bakes as voxels with the team's colour where its data puts it
// and quickly, its site looks stand in for the stages, and its own stages go up with nothing floating and the roof
// last. Broken looks are refused when the mod loads (run_tests' fixtures); looks that load but don't fit are caught
// here (tests/mods/look_misfit). The game's own buildings keep their models and their bakes' keys.
//   lobster mod_look_check.lobster -- [<mod id>] [dump:<folder>]   (default look_example; dump: each look's frames as PNGs)
import game.deps
import view.voxel_mesh
import model.buildings
import model.future
import model.steading
import model.buildings2
import model.build_stages
import model.vox_mesh
import model.look
import strategy  // (the strategy and fog addons install themselves: after every module their systems reach)
import visibility

fatal(gl.window("mod_look_check", 64, 64, gl.window_init_no_vsync))  // (models load their textures)
data_load()

var n_checks = 0
var n_failed = 0

def expect(ok:bool, what:string):
    n_checks++
    if not ok:
        n_failed++
        print "FAIL: " + what

var mod = "look_example"
var dump = ""
for(command_line_arguments()) a:
    if starts_with(a, "dump:"): dump = substring(a, 5, a.length - 5)
    else: mod = a

let TEAM_KEY = float3 { 1.0, 0.0, 1.0 }
let BAKE_BUDGET = 2.0  // seconds a look may take to bake (its whole frame; a site's stages are a frame each)

// The key's hue in a baked sprite, shaded (as the buildings' own check counts it).
def team_px(sprite:string, w:int, h:int) -> int:
    var n = 0
    for(w * h) p:
        let r = sprite[p * 4]
        let g = sprite[p * 4 + 1]
        let b = sprite[p * 4 + 2]
        if sprite[p * 4 + 3] == 255 and r > 50 and b > 50 and abs(r - b) * 4 < r + b and g * 3 < min(r, b): n++
    return n

// Whether a look's data puts the team's colour on it: a shape of "team", or a .vox colour mapped to it.
def wants_team(o:JV) -> bool:
    return exists(glist(o, "shapes")) s: gstr(s, "mat", "") == "team" or (exists(gobj(s, "mats").a) m: m.kind == J_STR and m.s == "team")

def bake(name:string, body:MNode) -> string, int, int:
    let t = seconds_elapsed()
    let sprite, w, h, _ = voxel_bake(body, true)
    let took = seconds_elapsed() - t
    expect(took < BAKE_BUDGET, "{name} bakes in {took} s (under {BAKE_BUDGET} s)")
    print "{name}: {w} x {h} px in {int(took * 1000.0)} ms"
    if dump != "": write_file("{dump}/{name}.png", png_bytes(map(sprite.length) i: sprite[i], w, h), 0, 1)
    return sprite, w, h

// A look made, baked, and (as a building's) held back stage by stage: nothing floats, the roof and lights wait.
def check_look(id:string, size:int, as_site:bool):
    let why = look_check_made(id, size)
    expect(why == "", "{id}: {why}")
    if why != "": return
    let p, o = look_find(id)
    assert p and o
    let sp = assert look_spec(id, TEAM_KEY)
    let sprite, w, h = bake(id, sp.body)
    expect(w > 0 and h > 0, "{id} bakes to a picture")
    if wants_team(o): expect(team_px(sprite, w, h) > 0, "{id}: the team\'s colour shows where its data puts it")
    else: expect(team_px(sprite, w, h) == 0, "{id}: no team colour where its data has none")
    if as_site: return
    for(AKB_BUILD_STAGES.length) st:
        let staged = assert look_spec(id, TEAM_KEY)
        akb_hold_back(staged.body, st)
        let seen = []::AkbBox
        for(staged.body.kids) k: akb_seen(k, node_xform(k), seen)
        let held = akb_held(seen, 0.0)
        for(seen) s, i:
            expect(held[i], "{id} stage {st}: a part floats at {s.lo.y} ({s.hi - s.lo} at {s.lo})")
            if find_string(s.node.meta, "roof") >= 0: expect(false, "{id} stage {st}: a roof part shows before it is finished")
            let m = s.node.mat
            if m and (m.unshaded or m.emission != float3_0) and find_string(s.node.meta, "scaffold") < 0:
                expect(false, "{id} stage {st}: a lit part shows before it is finished")
        if dump != "": bake("{id}_stage{st}", staged.body)

// ---- the game alone: no building has a look, and the bakes' keys are as they were
let base = lib_data("buildings.json")
for(gobj(base, "buildings").keys) type:
    for([ "stone", "thatch", "junk", "future", "steading" ]) arch:
        expect(look_key(base, type, arch) == "", "the game\'s {arch} {type} has no look of its own (its model, its bakes\' key as before)")

// ---- a mod's looks: each building it gives a look (a type it takes out has none: it's not there to draw)
def check_mod(id:string):
    let used = mods_use([ id ], append(mod_roots, [ "../tests/mods" ]))
    expect(used.length == 1 and used[0] == id, "{id} loads ({mods_refused.get(id, "")})")
    if used.length != 1: return
    let rec = pack_mods()[0]
    let bdata = lib_data("buildings.json")
    let mine = gobj(gobj(rec.data, "buildings.json"), "buildings")
    var n_looks = 0
    for(mine.keys) type:
        if has(gobj(bdata, "buildings"), type):
            let size = gint(at(gobj(bdata, "buildings"), type), "size", 0)
            let archs = [ "stone" ]
            for([ "look", "site_look" ]) key:
                let v = get(at(mine, type), key)
                if v and v.kind == J_OBJ: for(v.keys) a: if a != "*": push_new(archs, a)
            for(archs) arch:
                let look = look_of(bdata, type, arch)
                let sites = site_looks_of(bdata, type, arch)
                if look != "" or sites.length:
                    n_looks++
                    expect(look_key(bdata, type, arch) != "", "{arch} {type}: its look is in its bakes\' key")
                    if look != "": check_look(look, size, false)
                    for(sites) st: check_look(st, 0, true)
                    // (a changed look is another bake, and another mod: its data is in the pack's signature)
                    for(append(if look != "": [ look ] else: [], sites)) l:
                        let f = LOOK_DIR + l + ".json"
                        if has(rec.data, f):
                            expect(rec.sig != "", "{l} is in {rec.id}\'s data, so in its signature ({rec.sig})")
                            let was = at(rec.data, f)
                            let key_before = look_key(bdata, type, arch)
                            let changed = deep_copy(was)
                            set(changed, "_doc", jstr("changed"))
                            set(rec.data, f, changed)
                            expect(look_key(bdata, type, arch) != key_before, "{arch} {type}: a changed {l} changes its bakes\' key")
                            set(rec.data, f, was)
    expect(n_looks > 0, "{id} gives a building a look of its own")

check_mod(mod)

// ---- a look that loads but doesn't fit is caught here, with the reason; a mod that takes a building out is checked
// for the rest
if mod == "look_example":
    check_mod("look_removes")
    let misfit = mods_use([ "look_misfit" ], append(mod_roots, [ "../tests/mods" ]))
    expect(misfit.length == 1, "look_misfit loads (its data is sound: {mods_refused.get("look_misfit", "")})")
    let wide = look_check_made("wide", 2)
    expect(find_string(wide, "reaches past its 2 x 2 footprint") >= 0, "a look wider than its footprint is caught ({wide})")
    let floating = look_check_made("floating", 0)
    expect(find_string(floating, "doesn\'t stand on the ground") >= 0, "a look above the ground is caught ({floating})")

print "mod_look_check: {n_checks} checks, {n_failed} failed"
if n_failed > 0: set_exit_code(1)
