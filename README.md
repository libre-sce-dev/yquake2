# Yamagi Quake II for the PS4 and PS5

A port of [Yamagi Quake II](https://github.com/yquake2/yquake2) (8.81) to the
PS4 and PS5.

## Download
Prebuilt pkgs are on the [releases](../../releases)
page, and every CI build has one as an artifact.

## Building
With 7z, and the LibreSCE SDK and its libraries, which are in the
[releases of pacbrew](https://github.com/libre-sce-dev/pacbrew/releases):
```sh
export LIBRE_SCE_SDK=/opt/libre-sce-sdk
./build.sh ps4
./build.sh ps5
```
This fetches Yamagi Quake II and the game data (the Quake II demo, and Yamagi
Quake II's texture pack), and makes `yquake2-ps4.pkg` or `yquake2-ps5.pkg`. Set
`YQUAKE2_VER` to build another Yamagi Quake II tag or revision.

Yamagi Quake II is built without changes. What the consoles need is in
`sce.cmake`, which is added to its `CMakeLists.txt`, `sce_main.c`, which starts
the game, and `sce_fopen.c`, which opens the savegames.

## Usage
- The package has the demo's game data. The full game and the soundtrack are
  installed as add-on content, see below. The game data can also be copied to
  `/download0/.data/YamagiQ2`, which is where the config and the savegames are
  kept.
- The games of the mission packs, The Reckoning (`xatrix`) and Ground Zero
  (`rogue`), are in the package, without their game data.
- The controls are in `baseq2/config.cfg`, until they are changed in the
  game: the sticks move and look, R2 fires, L2 and cross jump, R3 crouches,
  the d-pad changes weapon and item, square uses an item, circle drops it,
  triangle is the inventory, the touch pad's button the help computer, and
  OPTIONS the menu.
- Graphics are OpenGL 3.2 with Mesa (zink on RADV). The OpenGL ES 3
  renderer is in the package too, and is tried if OpenGL fails.
- Sound is SDL's (no OpenAL), and HTTP downloads are not built in (no cURL).
- On a PS4 Pro, the game runs in Pro mode.
- The console's output is in the kernel log (klog).

## Add-on content
The game looks for game data in the add-on content that is installed for it: in
the full game, and in one other package. Both can be made here, from files that
you provide, in this repository's `baseq2/`:

| Add-on       | Script                | Files                                                       |
|--------------|-----------------------|-------------------------------------------------------------|
| Full game    | `build-fullgame.sh`   | `baseq2/pak0.pak`, `pak1.pak`, `pak2.pak`, `baseq2/video/*.cin` |
| Soundtrack   | `build-soundtrack.sh` | `baseq2/music/02.ogg` to `11.ogg`                           |

`pak1.pak` and `pak2.pak` are from the 3.20 point release, and the music is
the CD's tracks as Ogg Vorbis files, see Yamagi Quake II's
[installation guide](https://github.com/yquake2/yquake2/blob/master/doc/020_installation.md).
With the files in place, and `ps4` or `ps5` for the console:

```sh
./build-fullgame.sh ps4
./build-soundtrack.sh ps4
```

Each script makes a pkg next to it, from the project of the same name
(`fullgame.gp4`, or `fullgame.gp5` for the PS5), which lists the files: edit it
if yours differ. `build.sh` takes nothing but `config.cfg` from `baseq2/`, so
the game's own package stays the same.

## License
The files here are under the same license as Yamagi Quake II, the GNU General
Public License version 2 or (at your option) any later version, see
[LICENSE](LICENSE). The game data that the build script downloads is not part
of this repository, and is under its own licenses.
