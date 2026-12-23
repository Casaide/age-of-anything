#!/bin/sh
# The Steam Deck build (#296): the same game as the Mac app (#289), made by `creel build --target linux`, in a folder:
#   <out>/src/{lobster, default.lpak, data/}     Lobster for Linux x86_64 at Creel's LOBSTER_VERSION, the compiled game,
#                                                Lobster's own data (fonts, shaders)
#   <out>/src/{baked, icons, textures, sidecar}  the shipped art (prebake.sh), and online play's sidecar for Linux
#   <out>/data, <out>/assets                     the game's data and sounds (creel.json "ship"; none of our mods)
#   <out>/run.sh                                 starts the title screen (creel.json "app" "args"); words after it go to the game
#   <out>/install.sh                             puts it in Desktop mode's menu (then "Add to Steam"), runs logged to last_run.log
#   <out>/icon.png, <out>/src/build_id.txt       the menu's icon; the commit, for the title's foot (no git on a Deck)
#   <out>/mods_private/<id>                      only the private mods named in PRIVATE_MODS (your own Deck only)
# What the game writes (saves, settings, races, bake_cache) goes in src/, and a player's own mods in mods_private/.
# Lobster for Linux comes from, in order: LOBSTER_LINUX, ~/.creel/lobster-linux/<sha>/, CI's lobster-linux release (#486),
# else it's built in podman or docker from Creel's own Lobster (~/.creel/lobster, LOBSTER_SRC). creel.json's "lobster_for"
# names it through ~/.creel/lobster-linux/current.
# Usage: [PRIVATE_MODS="<id> ..."] src/deck/build.sh [out dir]   (default build/lobster_linux; needs node and npm)
set -e
here="$(cd "$(dirname "$0")/.." && pwd)"
root="$(cd "$here/.." && pwd)"
out="${1:-$root/build/lobster_linux}"
REPO="${REPO:-Casaide/age-of-anything}"
RELEASE="${RELEASE:-lobster-linux}"   # (one release; its assets are lobster-<commit>)
PODMAN_MACHINE="${PODMAN_MACHINE:-aoa-build}"
IMAGE="${IMAGE:-ubuntu:22.04}"   # (glibc 2.35: the Deck's SteamOS is newer, so it runs there)
creel="$("$root/tools/creel.sh")"
sha="$(tr -d ' \n' < "$creel/LOBSTER_VERSION")"
LOBSTER_SRC="${LOBSTER_SRC:-$HOME/.creel/lobster}"   # (Creel's own: the source at that commit, and Lobster's data)

linux="$HOME/.creel/lobster-linux/$sha"
mkdir -p "$linux/bin"
if [ -n "${LOBSTER_LINUX:-}" ]; then
	echo "== Lobster for Linux x86_64: $LOBSTER_LINUX"
	cp -f "$LOBSTER_LINUX" "$linux/bin/lobster"
elif [ -f "$linux/bin/lobster" ]; then
	echo "== Lobster for Linux x86_64 at $sha: have it"
elif curl -fsSL -o "$linux/bin/lobster.tmp" "https://github.com/$REPO/releases/download/$RELEASE/lobster-$sha"; then
	echo "== Lobster for Linux x86_64: CI's release ($RELEASE, lobster-$sha)"
	mv "$linux/bin/lobster.tmp" "$linux/bin/lobster"
else
	rm -f "$linux/bin/lobster.tmp"
	[ "$(git -C "$LOBSTER_SRC" rev-parse HEAD 2>/dev/null)" = "$sha" ] || { echo "no release for Lobster $sha, and $LOBSTER_SRC isn't at it (creel doctor --fix)"; exit 1; }
	ENGINE="${ENGINE:-$(command -v podman || command -v docker)}"
	[ -n "$ENGINE" ] || { echo "no release for Lobster $sha, and no podman or docker to build it"; exit 1; }
	echo "== Lobster for Linux x86_64: no release for $sha, building it ($ENGINE, $IMAGE)"
	case "$ENGINE" in */podman) podman machine start "$PODMAN_MACHINE" 2>/dev/null || true ;; esac
	"$ENGINE" run --rm --platform linux/amd64 -v "$LOBSTER_SRC:/lobster:ro" -v "$linux/bin:/out" "$IMAGE" sh -c "$(cat "$here/deck/lobster_linux.sh")"
fi
chmod +x "$linux/bin/lobster"
[ -d "$linux/data/shaders" ] || cp -R "$LOBSTER_SRC/data" "$linux/"   # (Lobster's own data and modules: the same on every OS)
[ -d "$linux/modules" ] || cp -R "$LOBSTER_SRC/modules" "$linux/"
ln -sfn "$sha" "$HOME/.creel/lobster-linux/current"

echo "== The buildings and props, baked once here and shipped (src/prebake.sh)"
"$here/prebake.sh"

echo "== The game (creel build)"
creel_cmd() { if [ -n "${CREEL:-}" ]; then node "$CREEL/bin/creel.js" "$@"; else creel "$@"; fi; }   # ($CREEL: another Creel)
# (the game compiled by a Lobster at the same commit as the one that runs it: Creel's own on a Mac, that one on Linux)
if [ "$(uname)" = Linux ]; then
	(cd "$root" && LOBSTER="$linux/bin/lobster" creel_cmd build --target linux)
else
	(cd "$root" && unset LOBSTER && creel_cmd build --target linux)
fi
mkdir -p "$out"
rsync -a --delete "$root/dist/age-of-anything-linux/" "$out/"
# Private mods (gitignored, never packed or shared) go in only when named, for your own device: PRIVATE_MODS="a b" (#263).
# Their renders/ and tools/ (sheets, generators) stay behind.
for id in $(echo "${PRIVATE_MODS:-}" | tr ',' ' '); do
	[ -f "$root/mods_private/$id/pack.json" ] || { echo "PRIVATE_MODS: no mod $id in mods_private/"; exit 1; }
	mkdir -p "$out/mods_private"
	rsync -a --exclude 'renders' --exclude 'tools' --exclude '*.import' --exclude '*.uid' --exclude '.DS_Store' \
		"$root/mods_private/$id/" "$out/mods_private/$id/"
	echo "== private mod $id included: this build is for your own device only, never share it"
done
commit="$(git -C "$root" rev-parse --short HEAD 2>/dev/null || echo unknown)"
[ -n "$(git -C "$root" status --porcelain --untracked-files=no 2>/dev/null)" ] && commit="$commit+changes"
echo "$commit" > "$out/src/build_id.txt"
rsvg-convert -w 512 -h 512 "$root/assets/art/ui/game_icon.svg" -o "$out/icon.png"
cp "$here/deck/install.sh" "$out/install.sh"
chmod +x "$out/install.sh" "$out/run.sh"
echo "== $(du -sh "$out" | cut -f1) in $out (build $commit)"
