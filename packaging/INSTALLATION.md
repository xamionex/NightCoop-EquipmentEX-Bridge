# Installation

This is the NightCoop 0.2.3-beta / Equipment-EX 1.3.3 bridge package v{version}
for Cyberpunk 2077 2.51. It also supports the optional WEAVE 1.7.0 extension
(1.6.4 also works).
It contains a modified NightCoop core DLL and is not a purely SDK-based addon.

## Requirements

- Cyberpunk 2077 2.51
- NightCoop 0.2.3-beta
- Equipment-EX 1.3.3 and its dependencies
- ArchiveXL
- RED4ext, redscript, TweakXL, Codeware and Cyber Engine Tweaks

For WEAVE, also install WEAVE 1.7.0 (or 1.6.4) and its dependencies: Inventory
Adjustments Hub, Mod Settings, RedData, RedFileSystem, RedFunctions, Redscript
Configuration Framework and Input Loader. WEAVE 1.7.0 requires RedFunctions;
the bridge itself does not import it.

Every participant must use the same NightCoop build, this bridge package and
matching cosmetic files.

## Amethyst or Vortex

1. Close the game.
2. Install this ZIP. The FOMOD asks which Equipment-EX setup you use:
   - **Standard Equipment-EX (no WEAVE)**: installs the bridge copy of
     `r6/scripts/EquipmentEx/EquipmentEx.reds`.
   - **WEAVE installed**: does not install the bridge copy. WEAVE's own
     `EquipmentEx.reds` is used.
3. Disable the older v1.30 bridge package.
4. Let the bridge win `red4ext/plugins/NightCoop/NightCoop.dll` over the stock
   NightCoop 0.2.3 file. The bridge DLL is the patched 0.2.3 build.
5. Let the bridge win `r6/scripts/EquipmentEx/EquipmentEx.Global.reds` over
   Equipment-EX and over WEAVE. WEAVE 1.7.0 ships its own Global; the bridge
   copy is a superset with the received-photo guards and 1.7.0's additions.
6. In standard mode, also let the bridge win
   `r6/scripts/EquipmentEx/EquipmentEx.reds` over Equipment-EX.
   In WEAVE mode, WEAVE must win `EquipmentEx.reds` over Equipment-EX.
7. Keep Equipment-EX 1.3.3 enabled for its other files, including
   `EquipmentEx.Localization.reds`.
8. Do not enable an older ArchiveXL guard package. This package does not ship an
   ArchiveXL DLL. Keep the normal ArchiveXL installation.
9. Deploy Mods. Fully restart the game.

## Manual

Close the game. Back up the files you replace. Copy the contents of `payload`
into the game root, accepting replacements. The bridge DLL must replace
`red4ext/plugins/NightCoop/NightCoop.dll`. Keep the normal Equipment-EX 1.3.3
installation and ArchiveXL.

- Standard Equipment-EX: also copy the payload's
  `r6/scripts/EquipmentEx/EquipmentEx.reds` over Equipment-EX.
- WEAVE: do not copy that file. Use WEAVE's `EquipmentEx.reds`. Copy the rest of
  the payload. The bridge's `EquipmentEx.Global.reds` must still replace both
  Equipment-EX's and WEAVE's copy.

Merge `switches.txt` instead of replacing a personal file.

## switches.txt

The package includes the required photo settings:

```ini
photo_live_pause_all = on
photo_double_place = off
photo_double_respawn = off
```

If `red4ext/plugins/NightCoop/switches.txt` already exists, merge these lines
rather than overwriting your personal settings.

## Logging

Bridge diagnostics are off by default. v1.33.1 prints nothing to the CET
console and does not create or write `photo-receiver.log`. To enable verbose
logging, create an empty file named `debug.flag` next to
`bin/x64/plugins/cyber_engine_tweaks/mods/NightCoopPhotoHairClock/init.lua`
and restart the game or reload the mod. Remove `debug.flag` and restart or
reload to disable logging again. An existing `photo-receiver.log` from an
older version is not deleted automatically and can be removed manually.

## Pinned DLL

The bundled DLL is built from the official NightCoop 0.2.3 2.51 DLL.

- Input SHA256: `{source_sha256}`
- Patched SHA256: `{patched_sha256}`

Do not apply this package to NightCoop 2.31 or a different build.

## Status

The v1.33.0 port to NightCoop 0.2.3 and the v1.33.1 logging change have been checked statically and by compile only. The native recipe passes its 21 structural checks and the scripts compile with zero errors with WEAVE 1.7.0, in standard mode, and in a minimal standard setup without RedFunctions. The Lua protocol, pose-refresh and debug-gate checks pass. It has not been run in game or in co-op yet. The in-game results for this bridge so far come from v1.32.x on NightCoop 0.2.2.
The special spider/visor attachment remains experimental.
