# Sharing a build

How to make the Mac and Steam Deck builds we hand to friends, what they do with them, and how to check online play.

## Making it

On the Mac, in this checkout, with Creel installed (`npm install -g github:Casaide/creel`):

```sh
make share
```

That bakes the buildings and props (`make bake`: quick when nothing changed), then `creel build --target macos` makes
`dist/age-of-anything-macos/Age of Anything.app` and `tools/mac/share.sh` zips it into `dist/age-of-anything-macos.zip`.
The app holds Lobster, the compiled game, `data/`, `assets/`, the baked art and the online-play sidecar (none of our mods: they
are engine experiments, not part of the game), so a first start doesn't bake. The menu's foot names the commit it was
made from.

The same `make share` then makes the Steam Deck's `dist/age-of-anything-deck.tar.gz` (`src/deck/build.sh`): the same
compiled game and content in a folder, with Lobster for Linux at Creel's `LOBSTER_VERSION` (from CI's `lobster-linux`
release, else built in podman or docker). A Mac app and a Deck from the same `make share` play each other online.

The build uses Creel's own Lobster (`~/.creel/lobster`, built the first time if it isn't there), not `$LOBSTER`. It runs
on Macs with the same chip as the one that built it: a build made on Apple silicon doesn't run on an Intel Mac.

The app isn't signed or notarised (that needs an Apple Developer account, for itch.io later), so macOS asks once before
it opens.

## The note for friends

> **Age of Anything for Mac**
>
> 1. Unzip it and drag **Age of Anything** into your Applications folder.
> 2. Open it. macOS says it can't check it for malicious software: press **Done**.
> 3. Open **System Settings**, then **Privacy & Security**, scroll down and press **Open Anyway** next to Age of
>    Anything. Confirm with your password, then press **Open Anyway** again.
>
> From then on it opens like any app. It needs a Mac with Apple silicon (M1 or later).
>
> If it still won't start, or online play says it can't start the sidecar, open Terminal and run this once:
>
> `xattr -dr com.apple.quarantine "/Applications/Age of Anything.app"`
>
> To play together: one of you picks **Play on the network**, then **Host a game**, and sends the join code. The other picks
> **Play on the network**, presses **Paste** and **Join**. You can each take any side before the host starts.
>
> To make your own mod: in the mod picker, press **Make a new mod**, then try a race like `jolly romans`. **Open my mods
> folder** shows its files; change them and press **Look again**. How it all works:
> https://github.com/Casaide/age-of-anything/blob/main/docs/modding.md

Saves, settings and the art the game bakes for new races go in `~/Library/Application Support/com.casaide.ageofanything`,
with the last run's log in `last_run.log` there. Deleting that folder starts the game fresh.

## The note for friends with a Steam Deck

> **Age of Anything for Steam Deck**
>
> 1. In Desktop mode, download the file and unpack it into your Games folder (right-click it in Dolphin, Extract, Extract
>    archive here). You get a folder called `age-of-anything`.
> 2. Open it and double-click `install.sh` (or run it in Konsole). Age of Anything is now in the menu under Games.
> 3. To play in Game mode: right-click it in the menu and pick **Add to Steam**.
>
> Your own mods go in `age-of-anything/mods_private/`. If it won't start, `last_run.log` in that folder says why.

## Checking online play between two Macs

The join code goes through the public Hyperswarm network, which the cloud can't reach, so this one is done by hand,
on two Macs on different networks (a phone hotspot is enough for the second).

1. Both Macs open the same zip's app (the build line at the menu's foot matches).
2. Mac A: **Play on the network**, **Host a game**. The waiting screen shows a code like `abcde-fghij` and copies it. The first
   announce can take up to half a minute.
3. Send the code to Mac B by message. Mac B: **Play on the network**, **Paste**, **Join**.
4. Mac B takes a side; Mac A starts. Play five minutes: train, fight, take a building down.
5. Pass: both see the same match, nothing stops with a desync, and the building goes on both.

The same check works between a Mac and a Deck from the same `make share`.

If the join fails, `last_run.log` in each Mac's Application Support folder says why. If the Mac's firewall is on, it may
ask whether `bare` (the sidecar) can accept incoming connections: allow it.
