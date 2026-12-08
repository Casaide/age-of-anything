#!/bin/sh
# Prints the path of the Creel this game runs on: the installed one (the `creel` command), or $CREEL if it is set.
# Creel is installed once, not kept in this repo:  npm install -g github:Casaide/creel  (or npm link in a clone of it).
#   tools/creel.sh                 Creel's folder
#   tools/creel.sh addons          the addons creel.json names, one a line, in its order
#   tools/creel.sh imports [dir]   Lobster's --import arguments for Creel's src and those addons, under dir (default:
#                                  Creel's folder), for a Lobster run that isn't through the creel command
# Everything it says goes to stderr; only the answer goes to stdout.
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
addons() { sed -n '/"addons"/,/}/s/^ *"\([a-z0-9-]*\)": *"[^"]*",*$/\1/p' "$ROOT/creel.json"; }
if [ "$1" = "addons" ]; then addons; exit 0; fi
if [ -n "$CREEL" ] && [ -f "$CREEL/LOBSTER_VERSION" ]; then
	dir="$CREEL"
elif ! command -v creel >/dev/null 2>&1; then
	echo "This game runs on Creel, which isn't installed. Install it with node's npm:" >&2
	echo "  npm install -g github:Casaide/creel     (or npm link in a clone of Casaide/creel)" >&2
	exit 1
else
	# (the creel command is Creel's bin/creel.js, linked from npm's bin folder)
	dir="$(node -e 'console.log(require("path").resolve(require("fs").realpathSync(process.argv[1]), "../.."))' "$(command -v creel)")"
	if [ ! -f "$dir/LOBSTER_VERSION" ]; then
		echo "the creel command at $(command -v creel) isn't in a Creel ($dir has no LOBSTER_VERSION)" >&2
		exit 1
	fi
fi
if [ "$1" = "imports" ]; then
	under="${2:-$dir}"
	printf '%s' "--import $under/src"
	for a in $(addons); do printf ' %s' "--import $under/addons/$a"; done
	echo
	exit 0
fi
echo "$dir"
