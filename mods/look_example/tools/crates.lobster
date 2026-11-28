// The supply crates beside the example house's door (#259): three crates stacked, each a grey box with dark edges, a
// team stripe (palette index 3, the look's `mats` makes it the team's colour) and an amber tag light (#ffb040, the
// look's lamp), written voxel by voxel as a .vox (no scene: one model, its z up, its -y side the front).
//   cd src && lobster ../mods/look_example/tools/crates.lobster
import std
import vec

let GREY, EDGE, TEAM, TAG = 1, 2, 3, 4
let COLOURS = [ 0xb4b8bc, 0x50565c, 0xff00ff, 0xffb040 ]

def le32(i:int) -> string:
    let s, at = write_int32_le("", 0, i)
    assert at == 4
    return s

def chunk(id:string, content:string) -> string: return id + le32(content.length) + le32(0) + content

let size = int3 { 12, 10, 11 }
let vox = []::int  // x, y, z, index
def crate(lo:int3, hi:int3):
    for(hi.z - lo.z + 1) dz: for(hi.y - lo.y + 1) dy: for(hi.x - lo.x + 1) dx:
        let p = lo + int3 { dx, dy, dz }
        let edges = (if p.x == lo.x or p.x == hi.x: 1 else: 0) + (if p.y == lo.y or p.y == hi.y: 1 else: 0) + (if p.z == lo.z or p.z == hi.z: 1 else: 0)
        var c = if edges >= 2: EDGE else: GREY
        if p.z == lo.z + (hi.z - lo.z) / 2 and edges < 2: c = TEAM
        if p.y == lo.y and p.x == hi.x - 2 and p.z == hi.z - 2: c = TAG
        append_into(vox, [ p.x, p.y, p.z, c ])
crate(int3 { 0, 0, 0 }, int3 { 6, 5, 4 })
crate(int3 { 6, 3, 0 }, int3 { 11, 9, 5 })
crate(int3 { 1, 1, 5 }, int3 { 6, 6, 10 })
var xyzi = le32(vox.length / 4)
var n = xyzi.length
for(vox) b:
    xyzi, n = write_int8_le(xyzi, n, b)
var rgba = ""
n = 0
for(256) i:
    let c = if i < COLOURS.length: COLOURS[i] else: 0x808080
    rgba, n = write_int32_le(rgba, n, ((c >> 16) & 255) | (c & 0xff00) | ((c & 255) << 16) | (255 << 24))
let body = chunk("SIZE", le32(size.x) + le32(size.y) + le32(size.z)) + chunk("XYZI", xyzi) + chunk("RGBA", rgba)
let main = "VOX " + le32(150) + "MAIN" + le32(0) + le32(body.length) + body
let out = "../data/voxel/models/crates.vox"  // (beside this tool: the mod's models)
assert write_file(out, main)
print "{out}: {vox.length / 4} voxels"
