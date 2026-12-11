// ------------------------------------------------------------------ our race generator's data contract (#273)
// What the generator reads beyond Creel's data contract (gen/datalib): the part candidates by slot and era, the
// uniques, the lexicon and its stop words, the cost curves and the creature-kit parts, read from each pack as Creel
// applies it (pack_reader_add) and cleared when the game's data loads again (lib_reset_add). And the checks of a mod's
// race data (race_check_pack). Imported right after gen.datalib, with the addons' data our packs have too, so a program
// that loads mods but runs no match or view reads and checks it: the strategy addon's mod checks (gen/kit_mods, its own
// files in a mod, Casaide/creel#346) and the iso addon's shot looks (gen/shot_looks, shots.json, Casaide/creel#348).

import gen.kit_mods
import gen.shot_looks

let MOD_BASE_ERAS = [ "bronze", "medieval", "gunpowder" ]

var lib_part_ids:[string] = []  // sorted
var lib_uniques = jobj()
var lib_lexicon = jobj()
var lib_stopwords:[string] = []  // sorted
let lib_curves = dictionary<string, [int]>(17)
var lib_cands = dictionary<string, [JV]>(31)  // slot|eras -> candidates

lib_reset_add("race data"):
    lib_uniques = jobj()
    lib_lexicon = jobj()
    lib_stopwords = []

// A mod may change the words (lexicon.json), which Creel doesn't read: race_check_pack checks them (Casaide/creel#346).
pack_data_add("race data", [ "lexicon.json" ]) d: ""

pack_reader_add("race data") p:
    let uq = pack_file(p, "uniques.json")
    if uq: lib_uniques = mod_merge(lib_uniques, at(uq, "themes"))
    let lex = pack_file(p, "lexicon.json")
    if lex:
        let words = gobj(lex, "words")
        for(words.keys) w:
            if not starts_with(w, "_"): set(lib_lexicon, w, at(words, w))
        for(gstrs(lex, "stopwords")) w: push_new(lib_stopwords, w)
        lib_stopwords = sorted_strs(lib_stopwords)
    let cc = pack_file(p, "cost_curves.json")
    if cc:
        for(cc.keys) id, n:
            if not starts_with(id, "_"): lib_curves.set(id, map(at(cc.a[n], "permille").a) v: as_int(v))
    let kits = pack_file(p, "creature_kit.json")
    if kits: lib_kit_parts(kits)
    lib_part_ids = sorted_strs(lib_parts.keys)
    lib_cands = dictionary<string, [JV]>(31)

// Creature-kit bodies (the bears): their head and leg parts made, as CreatureKit.complete() makes
// them. (What it fills in on the body itself, sockets, legs and poses, is for the views: 6b.)
def lib_kit_parts(file:JV):
    let kits = at(file, "kits")
    for(sorted_strs(lib_parts.keys)) id:
        let p = at(lib_parts, id)
        if has(p, "kit"):
            let k = at(kits, as_str(at(p, "kit")))
            let kp = at(k, "parts")
            let made = []::JV
            if has(k, "head"): made.push(made_part(as_str(at(kp, "head")), "head"))
            made.push(made_part(as_str(at(kp, "leg")), "leg"))
            if has(kp, "hind"): made.push(made_part(as_str(at(kp, "hind")), "leg"))
            for(made) m:
                let mid = as_str(at(m, "id"))
                if not has(lib_parts, mid): set(lib_parts, mid, m)

def made_part(id:string, slot:string) -> JV:
    let o = jobj()
    set(o, "id", jstr(id))
    set(o, "slot", jstr(slot))
    set(o, "tags", jarr([]))
    set(o, "stats", jobj())
    set(o, "points", jint(0))
    return o

def curve(id:string, points:int) -> int:
    let table = lib_curves.get(id)
    assert table
    assert points >= 0 and points < table.length
    return table[points]

def era_ok(p:JV, eras:[string]) -> bool:
    if not has(p, "era"): return true
    for(glist(p, "era")) e:
        if has_s(eras, as_str(e)): return true
    return false

// Parts for a slot allowed in the given eras, in sorted id order (innate parts are grown, never picked).
def candidates(slot:string, eras:[string]) -> [JV]:
    let key = slot + "|" + concat_string(eras, ",")
    let hit = lib_cands.get(key)
    if hit: return hit
    let out = []::JV
    for(lib_part_ids) id:
        let p = at(lib_parts, id)
        if gstr(p, "slot", "") == slot and era_ok(p, eras) and not gbool(p, "innate", false): out.push(p)
    lib_cands.set(key, out)
    return out

def creature_ids(flag:string) -> [string]:
    let ids = sorted_strs(lib_creatures.keys)
    if flag == "": return ids
    return filter(ids) id: gbool(at(lib_creatures, id), flag, false)

// Every architecture a race can have (the creatures' and cultures', and the default), sorted.
def all_architectures() -> [string]:
    let out = [ "thatch" ]
    for([ lib_creatures, lib_families ]) table:
        for(table.keys) k:
            let a = gstr(at(table, k), "architecture", "")
            if a != "" and not has_s(out, a): out.push(a)
    return sorted_strs(out)

// What's wrong with a mod's race data against the data before it, or "" (pack_check, gen/identity: Creel checks the rest
// first). The eras are the base game's, the mods' loaded before it and its own.
def race_check_pack(rec:Pack) -> string:
    let d = rec.data
    var eras = copy(MOD_BASE_ERAS)
    for(pack_mods()) m:
        if m.id != rec.id: eras = append(eras, gstrs(m.manifest, "eras"))
    eras = append(eras, gstrs(rec.manifest, "eras"))
    let slots = []::string
    for(lib_parts.keys) id: push_new(slots, gstr(at(lib_parts, id), "slot", ""))
    let replaces = gstrs(rec.manifest, "replaces")
    let new_parts = []::string
    for(glist(d, "parts.json")) p:
        if p.kind != J_OBJ or gstr(p, "id", "") == "": return "parts.json: a part without an id"
        let id = gstr(p, "id", "")
        let at_ = "parts.json {id}: "
        if has(lib_parts, id) and not has_s(replaces, id): return at_ + "already a part (list it in the manifest\'s \'replaces\' to replace it)"
        if not has_s(slots, gstr(p, "slot", "")): return at_ + "unknown slot \'{gstr(p, "slot", "")}\'"
        let pts = get(p, "points")
        if not pts or (pts.kind != J_INT and pts.kind != J_FLOAT) or as_float(pts) < 0.0: return at_ + "needs whole \'points\' (its price comes from them)"
        let tags = get(p, "tags")
        if not tags or tags.kind != J_ARR: return at_ + "needs \'tags\' (a list)"
        for(gstrs(p, "era")) e:
            if not has_s(eras, e): return at_ + "era \'{e}\' isn\'t the game\'s or in the manifest\'s \'eras\'"
        let tier = gint(p, "tier", 1)
        if tier < 1 or tier > 3: return at_ + "tier must be 1-3"
        new_parts.push(id)
    def has_part(id:string) -> bool: return has(lib_parts, id) or has_s(new_parts, id)
    let creatures = gobj(d, "creatures.json")
    let families = gobj(d, "families.json")
    for(creatures.keys) id:
        if not starts_with(id, "_"):
            var c = at(creatures, id)
            if has(c, "extends"):
                if not has(lib_creatures, gstr(c, "extends", "")): return "creatures.json {id}: extends unknown creature \'{gstr(c, "extends", "")}\'"
                c = mod_merge(at(lib_creatures, gstr(c, "extends", "")), c)
            for([ "body", "head" ]) key:
                if not has_part(gstr(c, key, "")): return "creatures.json {id}: its {key} \'{gstr(c, key, "")}\' isn\'t a part"
            for(gstrs(c, "families")) f:
                if not has(lib_families, f) and not has(families, f): return "creatures.json {id}: unknown culture \'{f}\'"
    for(families.keys) id:
        if not starts_with(id, "_") and has(at(families, id), "extends") and not has(lib_families, gstr(at(families, id), "extends", "")):
            return "families.json {id}: extends unknown culture \'{gstr(at(families, id), "extends", "")}\'"
    let words = gobj(gobj(d, "lexicon.json"), "words")
    for(words.keys) w:
        if not starts_with(w, "_"):
            let e = at(words, w)
            if has(e, "creature") and not has(lib_creatures, gstr(e, "creature", "")) and not has(creatures, gstr(e, "creature", "")):
                return "lexicon.json \'{w}\': unknown creature \'{gstr(e, "creature", "")}\'"
            if has(e, "family") and not has(lib_families, gstr(e, "family", "")) and not has(families, gstr(e, "family", "")):
                return "lexicon.json \'{w}\': unknown culture \'{gstr(e, "family", "")}\'"
            if has(e, "era") and not has_s(eras, gstr(e, "era", "")): return "lexicon.json \'{w}\': unknown era \'{gstr(e, "era", "")}\'"
            if has(e, "era") and not has(e, "note"): return "lexicon.json \'{w}\': an era word needs a \'note\' for hosts that keep that era out"
    for(d.keys) f:
        if starts_with(f, "rules/"):
            for(append(gstrs(at(d, f), "+era"), gstrs(at(d, f), "era"))) e:
                if not has_s(eras, e): return "{f}: unknown era \'{e}\'"
    return ""
