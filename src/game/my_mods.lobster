// A player's own mods (#292): they live in the last of Creel's mod folders (mods_private/: never shipped, and in the Mac
// app a real folder in Application Support, the shipped ones being in the read-only bundle). From here a player makes a
// starter mod that already works (assets/mod_starter/, a word that gives a hat), opens the folder to change it, and
// lists what's in it. The lobby's buttons call these; switching a mod on is the lobby's (fe_mods_set).

let MY_MODS = mod_roots[mod_roots.length - 1]
let MY_MOD_STARTER = "../assets/mod_starter"
let MY_MOD_WORDS = [ "jolly", "merry", "frosty", "snowy", "sparkly", "cosy", "twinkly", "festive" ]  // (a new mod's word and id: none is a game word)

// The mods in the player's folder, by id.
def my_mods() -> [Pack]:
    let found = mods_discover([ MY_MODS ])
    return map(sorted_strs(found.get_keys())) id: assert found.get(id)

// The first starter word no mod in any folder has yet (then festive_2, festive_3...).
def my_mod_free_id(root:string) -> string:
    let taken = mods_discover(append(mod_roots, [ root ])).get_keys()
    let free = filter(MY_MOD_WORDS) w: not has_s(taken, w)
    if free.length: return free[0]
    var n = 2
    while has_s(taken, "festive_{n}"): n++
    return "festive_{n}"

// A new mod in the player's folder, copied from the starter with its word as its id; its id ("" if it couldn't be written).
// (root: another folder, for the tests)
def my_mods_new(root = MY_MODS) -> string:
    let id = my_mod_free_id(root)
    let dir = root + "/" + id
    let name = capitalize(id)
    for(mod_files(MY_MOD_STARTER, "")) f:
        let text = read_file(MY_MOD_STARTER + "/" + f)
        assert text
        let slash = find_string_reverse(f, "/")
        launch_subprocess([ "/bin/mkdir", "-p", if slash < 0: dir else: dir + "/" + substring(f, 0, slash) ])
        let out = if ends_with(f, ".png"): text else: replace_string(replace_string(text, "STARTER", id), "NAME", name)
        if not write_file(dir + "/" + f, out): return ""
    let manifest = "\{\n \"id\": \"{id}\",\n \"name\": \"{name}\",\n \"tagline\": \"Type \\\"{id}\\\" with any race for a festive hat. Your own mod: make it yours.\",\n \"description\": \"A starter mod made in the game. It adds the word {id} and a hat that goes with it. Change it in your mods folder (Open my mods folder), then Look again. README.md says how.\",\n \"version\": \"0.1.0\",\n \"authors\": [],\n \"pictures\": [\n  \"picture.png\"\n ],\n \"load_order\": 100,\n \"depends\": [\n  \"{gstr(lib_pack, "id", "")}@{gstr(lib_pack, "version", "")}\"\n ],\n \"data\": \"data\",\n \"check\": \{\n  \"rules\": \"anything\",\n  \"prompts\": [\n   \"{id} romans\"\n  ]\n \}\n\}\n"
    return if write_file(dir + "/pack.json", manifest): id else: ""

// The player's mods folder, made if it isn't there yet: its full path, to show (in the Deck's Gaming Mode no file manager
// opens, so the player finds it by this in Desktop Mode).
def my_mods_where() -> string:
    let code, out = launch_subprocess([ "/bin/sh", "-c", "mkdir -p \"$1\" && cd \"$1\" && pwd", "sh", MY_MODS ])
    return if code == 0: tokenize(out, "\n", " ")[0] else: MY_MODS

// The player's mods folder opened in Finder (or the desktop's file manager), made first: whether one opened it.
def my_mods_open() -> bool:
    let dir = my_mods_where()
    let code, _out = launch_subprocess([ "/usr/bin/open", dir ])
    if code == 0: return true
    let code2, _out2 = launch_subprocess([ "/usr/bin/xdg-open", dir ])
    return code2 == 0
