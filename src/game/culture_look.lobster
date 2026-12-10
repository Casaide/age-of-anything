// A culture's look: its `ui` block (families.json) over the UI's direction, as a theme of Creel's game/ui
// (ui_theme_add), and what only this game draws from it: the crest, the banner's cut and its cloth.
// Imported after Creel's game/ui.

ui_theme_add("culture") culture: if has(lib_families, culture): gobj(family(culture), "ui") else: jobj()

class CultureLook:
    ornament:string  // the crest (icons/crest_<ornament>.png)
    banner:string    // the cut of a race's banner (fe_banner_cut)
    cloth:float4     // the banner's cloth (the culture's first cloth colour)

let culture_looks = dictionary<string, CultureLook>(32)

// A direction's own crest and banner, its cloth from its faces.
def direction_culture(dir:JV) -> CultureLook:
    let face = ui_look_dir(dir).face
    return CultureLook { gstr(dir, "ornament", "sun"), gstr(dir, "banner", "swallowtail"), face * float4 { 1.15, 1.15, 1.15, 1.0 } + float4 { 0.06, 0.06, 0.06, 0.0 } }

def culture_look_of(culture:string) -> CultureLook:
    let had = culture_looks.get(culture)
    if had: return had
    let cl = direction_culture(ui_dir_of(culture))
    let cloth = if culture != "" and has(lib_families, culture): glist(family(culture), "cloth") else: []
    if cloth.length: cl.cloth = hex4(as_str(cloth[0]))
    culture_looks.set(culture, cl)
    return cl
