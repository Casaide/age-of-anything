# Builds for every platform, and a way to hand them to the Steam Deck (#446). Each target only calls the platform's own
# script, which says what it needs at its top. `make` alone lists the targets.
#   make mac | deck | mobile | all     build (mac bakes the shipped art first: make bake)
#   make share                          the Mac app and the Deck's folder to hand out, the art baked in (docs/sharing.md)
#   make serve                    serve what is built on the local network (the Deck fetches it from here)
#   make deck serve                     build the Deck's and serve it
#   PRIVATE_MODS=<id> make deck serve   the same with a private mod from mods_private/ (your own Deck only)
# Settings: LOBSTER (the Mac's lobster binary), LOBSTER_SRC (the Lobster checkout the Deck and Android builds compile),
# PORT (serve's port).

LOBSTER ?= $(HOME)/Dev/lobster/bin/lobster
LOBSTER_SRC ?= $(HOME)/Dev/lobster
PORT ?= 8080
export LOBSTER LOBSTER_SRC PORT

.PHONY: help all mac mac_sidecar bake deck mobile android serve creel share

help:
	@echo "make mac      macOS: build/mac/Age of Anything.app (a dev build that runs this checkout; tools/mac/make_app.sh), with online play's sidecar"
	@echo "make share    to hand out: dist/age-of-anything-macos.zip (the Mac app) and dist/age-of-anything-deck.tar.gz (the Deck), art baked in (docs/sharing.md)"
	@echo "make bake     the shipped props and buildings, baked into src/baked/ for both densities (src/prebake.sh); make mac runs it"
	@echo "make deck     Steam Deck: build/lobster_linux, the game from creel build with Lobster for Linux at Creel's LOBSTER_VERSION (CI's release, else podman/docker; src/deck/build.sh)"
	@echo "              PRIVATE_MODS=<id> adds a private mod from mods_private/ (your own Deck only, never shared)"
	@echo "make mobile   Android: build/android/age-of-anything.apk (needs the SDK, NDK, JDK 17+; src/android/build.sh)"
	@echo "make all      all three"
	@echo "make serve    serve what is built on port $(PORT), and print the line to run on the Deck (tools/serve.sh)"
	@echo "Settings: LOBSTER=$(LOBSTER) LOBSTER_SRC=$(LOBSTER_SRC) PORT=$(PORT)"

all: mac deck mobile

# (Creel installed first: without it every program fails to compile, #495, #265)
creel:
	@tools/creel.sh > /dev/null

mac: bake mac_sidecar
	tools/mac/make_app.sh

# (online play's sidecar, #44: bare and Hyperswarm for this Mac, in src/sidecar where the game looks; needs node and npm)
mac_sidecar: creel
	tools/sidecar_pack.sh darwin-$(shell uname -m | sed 's/x86_64/x64/') src/sidecar

# (the Mac app and the Deck's folder to hand out, the art baked in: tools/mac/share.sh, docs/sharing.md)
share: bake
	tools/mac/share.sh

bake: creel
	src/prebake.sh

deck: creel
	src/deck/build.sh

mobile android: creel
	src/android/build.sh

serve:
	tools/serve.sh
