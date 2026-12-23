#!/bin/sh
# The builds to hand out: dist/age-of-anything-macos.zip, Age of Anything.app with the baked art inside (#289), and
# dist/age-of-anything-deck.tar.gz, the Steam Deck's folder (src/deck/build.sh, #296). Both from creel build (Creel's own Lobster, so not $LOBSTER). The app names this commit at the menu's foot (build_id.txt: there's
# no git where it runs). make share bakes first. docs/sharing.md says what friends do with it. $CREEL: another Creel's
# folder to build with (as tools/creel.sh), else the installed creel command.
set -e
root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root"
if [ -n "${CREEL:-}" ]; then env -u LOBSTER node "$CREEL/bin/creel.js" build --target macos; else env -u LOBSTER creel build --target macos; fi
app="dist/age-of-anything-macos/Age of Anything.app"
commit="$(git rev-parse --short HEAD)"
[ -z "$(git status --porcelain --untracked-files=no)" ] || commit="$commit+changes"
echo "$commit" > "$app/Contents/Resources/age-of-anything/src/build_id.txt"
zip="dist/age-of-anything-macos.zip"
ditto -c -k --sequesterRsrc --keepParent "$app" "$zip.tmp"
mv -f "$zip.tmp" "$zip"
echo "== $zip ($(du -h "$zip" | cut -f1), build $commit)"

# The Deck's: the same game in a folder, Lobster for Linux beside it
src/deck/build.sh "$root/dist/deck/age-of-anything"
COPYFILE_DISABLE=1 tar -czf dist/age-of-anything-deck.tar.gz.tmp -C dist/deck age-of-anything   # (no macOS ._ files)
mv -f dist/age-of-anything-deck.tar.gz.tmp dist/age-of-anything-deck.tar.gz
echo "== dist/age-of-anything-deck.tar.gz ($(du -h dist/age-of-anything-deck.tar.gz | cut -f1))"
