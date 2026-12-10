// A building's look from a pack's data (#259), its data side: which look a building wears, its bakes' key, and the
// pack's check of its looks (pack_check, gen/identity). Making one is model/look.lobster; the format is in
// docs/modding.md, "A building's own look".
import gen.json
import gen.sha256
import gen.datalib
import gen.race_data
import view.vox

let LOOK_DIR = "voxel/buildings/"
let LOOK_MATS = [ "wood", "stone", "mud", "tin", "brick", "plaster", "terracotta", "terracotta_dark", "felt", "weave", "thatch" ]  // the game's building materials a look may name
let LOOK_SHAPES = [ "box", "cyl", "ball", "dome", "rod", "slab", "arch", "model" ]
let LOOK_KEYS = [ "_doc", "materials", "shapes", "door", "window", "smoke", "lantern", "lights", "doorway" ]
let LOOK_SHAPE_KEYS = [ "_doc", "box", "cyl", "ball", "dome", "rod", "slab", "arch", "model", "at", "to", "size", "r", "h", "sides", "scale", "rot",
                        "points", "thick", "span", "rise", "band", "depth", "voxel", "mats", "mat", "roof" ]
let LOOK_VOXEL = 1.0 / 32.0  // a .vox voxel's size, world units, unless the shape says

// The pack (last in load order) with look `id`, and the look; nil when none has it.
def look_find(id:string) -> Pack?, JV?:
    var k = lib_packs.length - 1
    while k >= 0:
        let p = lib_packs[k]
        let o = get(p.data, LOOK_DIR + id + ".json")
        if o: return p, o
        k--
    return nil, nil

// The look a building wears in an architecture ("" for none: its model is the game's).
def look_pick(v:JV?, arch:string) -> string:
    if not v: return ""
    if v.kind == J_STR: return v.s
    if v.kind == J_OBJ: return gstr(v, arch, gstr(v, "*", ""))
    return ""

def look_of(bdata:JV, type:string, arch:string) -> string: return look_pick(get(gobj(gobj(bdata, "buildings"), type), "look"), arch)

// Its site's looks, a stage each (the last kept for the stages after it); [] for the look's own stages.
def site_looks_of(bdata:JV, type:string, arch:string) -> [string]:
    let v = get(gobj(gobj(bdata, "buildings"), type), "site_look")
    if not v: return []
    if v.kind == J_ARR: return map(v.a) x: look_pick(x, arch)
    let one = look_pick(v, arch)
    return if one == "": [] else: [ one ]

// What a building's looks are made of in an architecture, for its bakes' key: "" when it wears the game's model.
def look_key(bdata:JV, type:string, arch:string) -> string:
    let id = look_of(bdata, type, arch)
    let sites = site_looks_of(bdata, type, arch)
    if id == "" and not sites.length: return ""
    var t = ""
    for(append([ id ], sites)) l:
        let p, o = look_find(l)
        if p and o:
            t += l + stringify(o)
            for(glist(o, "shapes")) s:
                if has(s, "model"): t += sha256_text(read_file(p.root + "/voxel/models/" + gstr(s, "model", "")) or "")
    return sha256_text(t).substring(0, 16)

def look_bad_v3(o:JV, k:string) -> bool:
    let v = get(o, k)
    return v and (v.kind != J_ARR or v.a.length != 3 or (exists(v.a) x: x.kind != J_INT and x.kind != J_FLOAT))

// What's wrong with look `id` of pack p (and the packs before it), "" for nothing: its keys, shapes, materials and
// models. (Made, it must stand on the ground inside its footprint too: look_check_made, model/look.)
def look_check(p:Pack, id:string) -> string:
    let at_ = "{LOOK_DIR}{id}.json: "
    if id == "materials": return at_ + "\'materials\' is the voxel kit\'s own file, not a look"
    let o = get(p.data, LOOK_DIR + id + ".json")
    if not o:
        let q, found = look_find(id)
        if not q or not found: return "no look \'{id}\' ({LOOK_DIR}{id}.json in this mod or one before it)"
        return ""
    if o.kind != J_OBJ: return at_ + "isn\'t an object"
    for(o.keys) k:
        if not has_s(LOOK_KEYS, k): return at_ + "no key \'{k}\' (keys: {concat_string(LOOK_KEYS, ", ")})"
    for([ "door", "window", "smoke", "lantern" ]) k:
        if look_bad_v3(o, k): return at_ + "\'{k}\' must be [x, y, z]"
    let own = gobj(o, "materials")
    for(own.keys) name, n:
        let m = own.a[n]
        if m.kind != J_OBJ: return at_ + "material \'{name}\' isn\'t an object"
        let rgb = gstr(m, "rgb", "")
        if rgb.length != 7 or rgb[0] != '#': return at_ + "material \'{name}\' needs \'rgb\' as \"#rrggbb\""
        let base = gstr(m, "base", "")
        if base != "" and not has_s(LOOK_MATS, base): return at_ + "material \'{name}\': base \'{base}\' isn\'t one of the game\'s ({concat_string(LOOK_MATS, ", ")})"
    def mat_ok(name:string) -> bool: return name == "team" or has(own, name) or has_s(LOOK_MATS, name)
    let shapes = glist(o, "shapes")
    if not shapes.length: return at_ + "needs \'shapes\' (a list)"
    for(shapes) s, i:
        let sat = at_ + "shape {i + 1}: "
        if s.kind != J_OBJ: return sat + "isn\'t an object"
        for(s.keys) k:
            if not has_s(LOOK_SHAPE_KEYS, k): return sat + "no key \'{k}\'"
        let kinds = filter(LOOK_SHAPES) k: has(s, k)
        if kinds.length != 1: return sat + "needs one of {concat_string(LOOK_SHAPES, ", ")}"
        let kind = kinds[0]
        if kind != "model" and kind != "slab" and look_bad_v3(s, kind): return sat + "\'{kind}\' must be [x, y, z]"
        for([ "at", "to", "size", "rot", "scale" ]) k:
            if look_bad_v3(s, k): return sat + "\'{k}\' must be [x, y, z]"
        if has(s, "mat") and not mat_ok(gstr(s, "mat", "")): return sat + "no material \'{gstr(s, "mat", "")}\' (the look\'s own, \'team\', or {concat_string(LOOK_MATS, ", ")})"
        if kind == "rod" and not has(s, "to"): return sat + "a rod needs \'to\'"
        if kind == "slab":
            let pts = glist(s, "points")
            if pts.length < 3 or (exists(pts) q: q.kind != J_ARR or q.a.length != 2): return sat + "a slab needs \'points\', 3 or more [x, y]"
        if kind == "model":
            let file = gstr(s, "model", "")
            let bytes = read_file(p.root + "/voxel/models/" + file)
            if not bytes: return sat + "no model \'{file}\' in data/voxel/models"
            let f = vox_parse(bytes)
            if f.error != "": return sat + "{file}: {f.error}"
            for(gobj(s, "mats").keys) k, n:
                if not mat_ok(as_str(gobj(s, "mats").a[n])): return sat + "{file}\'s {k}: no material \'{as_str(gobj(s, "mats").a[n])}\'"
            if has(s, "voxel") and as_float(at(s, "voxel")) <= 0.0: return sat + "\'voxel\' must be more than 0"
    return ""

// Every look a pack's buildings name, checked (pack_check, hooks/active): "" or the first thing wrong.
def look_check_pack(p:Pack) -> string:
    let mine = gobj(gobj(p.data, "buildings.json"), "buildings")
    for(mine.keys) type:
        for([ "look", "site_look" ]) key:
            let v = get(at(mine, type), key)
            if v:
                let ids = []::string
                if v.kind == J_STR: ids.push(v.s)
                elif v.kind == J_OBJ or v.kind == J_ARR:
                    for(v.a) x:
                        if x.kind == J_STR: ids.push(x.s)
                        elif x.kind == J_OBJ and key == "site_look": for(x.a) y: ids.push(as_str(y))
                        else: return "buildings.json {type}: \'{key}\' names a look by id, or by architecture"
                else: return "buildings.json {type}: \'{key}\' names a look by id, or by architecture"
                for(ids) id:
                    let why = look_check(p, id)
                    if why != "": return "buildings.json {type}: {why}"
    for(p.data.keys) f:  // (and a look no building names yet: still checked, so a typo doesn't wait for its first use)
        if starts_with(f, LOOK_DIR) and ends_with(f, ".json") and find_string(substring(f, LOOK_DIR.length, f.length - LOOK_DIR.length), "/") < 0:
            let id = substring(f, LOOK_DIR.length, f.length - LOOK_DIR.length - 5)
            let why = look_check(p, id)
            if why != "": return why
    return ""
