// A building's look from a pack's data (#259): a mod's building (or one it changes) wears a model made of shapes, a
// MagicaVoxel model, or both, with no Lobster code. buildings.json names it:
//   "look": "<id>"                      (or by architecture: {"<arch>": "<id>", "*": "<id>"})
//   "site_look": "<id>" | ["<id>", ...] (its site, a stage each, the last kept: a marker, a beacon; else the look's own
//                                        stages, held back by height with a scaffold, as the game's buildings)
// and data/voxel/buildings/<id>.json is the look: its materials, its shapes and its points, in world units (a tile is
// 1; y up; the footprint's middle at the origin; the door's side, +z, faces the camera). docs/modding.md has the format.
// Its .vox models are the pack's data/voxel/models/*.vox. A look is part of its pack's signature (gen/mods: the parsed
// data and the models), and of its bakes' key (look_key), so a changed look is a different mod and bakes again.
// pack_check (gen/identity) refuses a pack whose look is broken, with the reason; a look that can't be made in play
// falls back to the model of the building it extends, with a log line.
// Needs (imported before this file): gen/look_data, model/kit, model/base, model/buildings, model/build_stages,
// model/vox_mesh.

let LOOK_MARGIN = 0.15  // how far past its footprint's edge a look may reach (eaves, steps), world units

// ---- making one

def look_v3(v:JV?, fallback:float3) -> float3:
    if not v or v.kind != J_ARR or v.a.length != 3: return fallback
    return float3 { as_float(v.a[0]), as_float(v.a[1]), as_float(v.a[2]) }

def look_num(o:JV, k:string, fallback:float) -> float:
    let v = get(o, k)
    return if v and (v.kind == J_INT or v.kind == J_FLOAT): as_float(v) else: fallback

def look_hex(s:string) -> float3:
    let n = string_to_int(s.substring(1, 6), 16)
    return float3 { float((n >> 16) & 255), float((n >> 8) & 255), float(n & 255) } / 255.0

// A material by name: the look's own ("materials"), the team's colour ("team"), or one of the game's (LOOK_MATS).
// (a fresh one each time: bm's are shared, and a look's tint must never reach another building's, #205)
def look_mat(look:JV, name:string, team:float3) -> MMat:
    if name == "team": return bcloth(team)
    let own = get(gobj(look, "materials"), name)
    if own:
        let base = gstr(own, "base", "")
        let c = look_hex(gstr(own, "rgb", "#ffffff"))
        if gbool(own, "glow", false): return bglow(c)
        if base != "":
            let m = bmat_make(base)
            m.albedo = c
            return m
        return bflat(c, look_num(own, "rough", 0.6), look_num(own, "metal", 0.0))
    return bmat_make(name)

// A .vox model's palette index as a material: the shape's "mats" (by index, "12", or colour, "#rrggbb"), else its
// colour, glowing where the .vox marks it emissive.
def look_vox_mat(look:JV, shape:JV, f:vox_file, index:int, team:float3) -> MMat:
    let rgb = f.palette[index - 1]
    let hex = "#" + number_to_string(rgb, 16, 6)
    let by = gobj(shape, "mats")
    let name = gstr(by, string(index), gstr(by, hex, ""))
    if name != "": return look_mat(look, name, team)
    let c = float3 { float((rgb >> 16) & 255), float((rgb >> 8) & 255), float(rgb & 255) } / 255.0
    if vox_mat_type(f, index) == "_emit": return bglow(c)
    return bflat(c, 0.7)

// An arch's band: a half ellipse `span` wide and `rise` high (inside), `band` thick, as slab points.
def look_arch_pts(span:float, rise:float, band:float) -> [float2]:
    let out = []::float2
    let steps = 14
    for(steps + 1) k:
        let a = float(k) * 180.0 / float(steps)
        out.push(float2 { cos(a) * (span * 0.5 + band), sin(a) * (rise + band) })
    for(steps + 1) k:
        let a = 180.0 - float(k) * 180.0 / float(steps)
        out.push(float2 { cos(a) * span * 0.5, sin(a) * rise })
    return out

// One shape as a node (nil: a .vox that can't be read).
def look_shape(look:JV, s:JV, p:Pack, team:float3) -> MNode?:
    let mat = look_mat(look, gstr(s, "mat", "plaster"), team)
    let rot = look_v3(get(s, "rot"), float3_0)
    let scl = look_v3(get(s, "scale"), float3_1)
    var n:MNode? = nil
    if has(s, "box"):
        n = bmi(box_mesh(look_v3(get(s, "size"), float3_1 * 0.1), 0, 0, 0), mat, look_v3(get(s, "box"), float3_0), rot, scl)
    elif has(s, "cyl"):
        let r = get(s, "r")
        let r_top = if r and r.kind == J_ARR: as_float(r.a[0]) else: look_num(s, "r", 0.1)
        let r_bot = if r and r.kind == J_ARR: as_float(r.a[1]) else: r_top
        n = bmi(cylinder_mesh(r_top, r_bot, look_num(s, "h", 0.1), gint(s, "sides", 16), 4, true, true), mat, look_v3(get(s, "cyl"), float3_0), rot, scl)
    elif has(s, "ball"):
        let r = look_num(s, "r", 0.1)
        n = bmi(sphere_mesh(r, r * 2.0, 24, 12, false), mat, look_v3(get(s, "ball"), float3_0), rot, scl)
    elif has(s, "dome"):
        let r = look_num(s, "r", 0.1)
        n = bmi(sphere_mesh(r, r, 24, 8, true), mat, look_v3(get(s, "dome"), float3_0), rot, scl)
    elif has(s, "rod"):
        let r = get(s, "r")
        let r1 = if r and r.kind == J_ARR: as_float(r.a[0]) else: look_num(s, "r", 0.02)
        let r2 = if r and r.kind == J_ARR: as_float(r.a[1]) else: r1
        n = rod(look_v3(get(s, "rod"), float3_0), look_v3(get(s, "to"), float3_0), r1, r2, mat, false)
    elif has(s, "slab") or has(s, "arch"):
        let arch_pts = look_arch_pts(look_num(s, "span", 0.5), look_num(s, "rise", 0.4), look_num(s, "band", 0.06))
        let pts = if has(s, "arch"): arch_pts else: map(glist(s, "points")) q: float2 { as_float(q.a[0]), as_float(q.a[1]) }
        let at = look_v3(get(s, if has(s, "arch"): "arch" else: "slab"), float3_0)
        n = bmi(slab_mesh(pts, look_num(s, if has(s, "arch"): "depth" else: "thick", 0.05)), mat, at, rot, scl)
    elif has(s, "model"):
        let bytes = read_file(p.root + "/voxel/models/" + gstr(s, "model", ""))
        if not bytes: return nil
        let f = vox_parse(bytes)
        if f.error != "": return nil
        let vm = vox_meshes(f, look_num(s, "voxel", LOOK_VOXEL))
        let holder = bmi(new_mesh(), mat, look_v3(get(s, "at"), float3_0), rot, scl)
        holder.mesh = nil
        holder.mat = nil
        for(vm.meshes) m, k: add_child(holder, mesh_node(m, look_vox_mat(look, s, f, vm.index[k], team)))
        n = holder
    let made = n
    if made and gbool(s, "roof", false):
        made.meta = "roof"  // (the roof goes on last at a site: model/build_stages)
        for(made.kids) k: k.meta = "roof"
    return made

// Look `id` as a building's model (its points, lights and doorway as the game's builders give them); nil when no pack
// has it or a part of it can't be made.
def look_spec(id:string, team:float3) -> BSpec?:
    let p, o = look_find(id)
    if not p or not o: return nil
    let body = mnode()
    for(glist(o, "shapes")) s:
        let n = look_shape(o, s, p, team)
        if not n: return nil
        add_child(body, n)
    let sp = bspec(body)
    bpt(sp, "door", look_v3(get(o, "door"), float3 { 0.0, 0.0, 0.5 }))
    for([ "window", "smoke", "lantern" ]) k:
        if has(o, k): bpt(sp, k, look_v3(get(o, k), float3_0))
    blights(sp, map(glist(o, "lights")) l: look_v3(l, float3_0))
    let dw = glist(o, "doorway")  // [foot x, y, z, width, height]
    if dw.length == 5: bdoorway(sp, bld_doorway(float3 { as_float(dw[0]), as_float(dw[1]), as_float(dw[2]) }, as_float(dw[3]), as_float(dw[4])))
    return sp

// A building's model from its look in an architecture, or nil (it has none, or it can't be made: then the model of the
// one it extends, said once).
let look_failed = dictionary<string, bool>(8)
def look_building(bdata:JV, arch:string, type:string, team:float3) -> BSpec?:
    let id = look_of(bdata, type, arch)
    if id == "": return nil
    let sp = look_spec(id, team)
    if not sp and not look_failed.get(id, false):
        look_failed.set(id, true)
        print "look \'{id}\' of {type} can\'t be made: it wears the model of what it extends"
    return sp

// ---- checking one

// The world box of every part of a model drawn (its points' parts are boxes too).
def look_bounds(body:MNode) -> float3, float3:
    var lo = float3_1 * 1000000000.0
    var hi = float3_1 * -1000000000.0
    let boxes = []::AkbBox
    for(body.kids) k: akb_seen(k, node_xform(k), boxes)
    for(boxes) b:
        lo = min(lo, b.lo)
        hi = max(hi, b.hi)
    return lo, hi

// What's wrong with look `id` made (look_check first): it stands on the ground, inside its footprint of `size` tiles
// (0: not checked). "" for nothing.
def look_check_made(id:string, size:int) -> string:
    let at_ = "{LOOK_DIR}{id}.json: "
    let sp = look_spec(id, float3 { 1.0, 0.0, 1.0 })
    if not sp: return at_ + "can\'t be made"
    let lo, hi = look_bounds(sp.body)
    if lo.y < -0.02 or lo.y > 0.05: return at_ + "doesn\'t stand on the ground: its lowest part is at y {lo.y}"
    if size > 0:
        let half = float(size) * 0.5 + LOOK_MARGIN
        if lo.x < -half or hi.x > half or lo.z < -half or hi.z > half:
            return at_ + "reaches past its {size} x {size} footprint: x {lo.x} to {hi.x}, z {lo.z} to {hi.z} (at most {half} from the middle)"
    return ""
