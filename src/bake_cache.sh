# The bake cache (the buildings, props and voxel units baked are kept there): made if missing, and emptied when the bake
# version changes, as the old bakes are never read again. Sourced from the folder this script is in (play.sh, sheet.sh,
# the Deck's run.sh).
# (Creel's bake_cache.lobster: the installed Creel's, or a build's own copy in ../creel where there's no tools/, the Deck, #265)
if [ -x ../tools/creel.sh ]; then creel_dir="$(../tools/creel.sh)" || exit 1; else creel_dir=../creel; fi
version=$(sed -n 's/^let BAKE_VERSION = \([0-9]*\).*/\1/p' "$creel_dir/src/view/bake_cache.lobster")
mkdir -p bake_cache
if [ "$(cat bake_cache/version 2>/dev/null)" != "$version" ]; then
	find bake_cache -mindepth 1 -delete
	echo "$version" > bake_cache/version
fi
