# Installation

This is the NightCoop 0.2.2-beta / Equipment-EX 1.3.3 bridge package v{version}
for Cyberpunk 2077 2.5. It also supports the optional WEAVE 1.7.0 extension
(1.6.4 also works).
It contains a modified NightCoop core DLL and is not a purely SDK-based addon.

## Requirements

- Cyberpunk 2077 2.5
- NightCoop 0.2.2-beta for game 2.5, protocol 201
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
   NightCoop 0.2.2 file. The bridge DLL is the patched 0.2.2 build.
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

## Pinned DLL

The bundled DLL is built from the official NightCoop 0.2.2 2.5 DLL.

- Input SHA256: `{source_sha256}`
- Patched SHA256: `{patched_sha256}`

Do not apply this package to NightCoop 2.31 or a different build.

## Status

The v1.32.3 scripts compile against Equipment-EX 1.3.3, WEAVE 1.6.4 and WEAVE
1.7.0 with the bridge Global winning over WEAVE's copy, and in standard mode
with and without RedFunctions, all with zero errors. The bridge Global now
carries WEAVE 1.7.0's RedFunctions additions behind ModuleExists guards, so let
the bridge win `r6/scripts/EquipmentEx/EquipmentEx.Global.reds` over WEAVE too.
The WEAVE mode loaded an existing Equipment-EX 1.3.3 save in single-player on
2026-12-08 and was confirmed working in co-op on 2026-12-09 on WEAVE 1.6.4.
A two-instance photo session on 2026-12-12 with WEAVE 1.7.0 and the merged
Global compiled with zero errors and accepted 11 exact slot maps with 0
refused. The v1.32.1 standard photo test on 2026-12-10 verified the partner's
head, hair, headwear, mask and technosight, one-step outfit changes and the
empty outfit. The special spider/visor attachment remains experimental.
