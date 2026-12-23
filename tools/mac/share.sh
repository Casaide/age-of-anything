#!/bin/sh
# The Mac app to hand out (#289): dist/age-of-anything-macos.zip, Age of Anything.app with the baked art inside, from
# creel build (Creel's own Lobster, so not $LOBSTER). The app names this commit at the menu's foot (build_id.txt: there's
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
