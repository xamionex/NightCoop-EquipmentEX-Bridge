# Installation

This is the NightCoop 0.2.2-beta / Equipment-EX 1.3.3 bridge package v{version}
for Cyberpunk 2077 2.5. It also supports the optional WEAVE 1.6.4 extension.
It contains a modified NightCoop core DLL and is not a purely SDK-based addon.

## Requirements

- Cyberpunk 2077 2.5
- NightCoop 0.2.2-beta for game 2.5, protocol 201
- Equipment-EX 1.3.3 and its dependencies
- ArchiveXL
- RED4ext, redscript, TweakXL, Codeware and Cyber Engine Tweaks

For WEAVE, also install WEAVE 1.6.4 and its dependencies: Inventory Adjustments
Hub, Mod Settings, RedData, RedFileSystem, RedFunctions, Redscript Configuration
Framework and Input Loader.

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
   Equipment-EX.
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
  the payload. The bridge's `EquipmentEx.Global.reds` must still replace
  Equipment-EX's copy.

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

The v1.32 scripts compile against both Equipment-EX 1.3.3 and WEAVE 1.6.4. The
WEAVE mode loaded an existing Equipment-EX 1.3.3 save in single-player on
2026-12-08 and was confirmed working in co-op on 2026-12-09. The earlier v1.31
standard co-op test loaded the patched DLL, compiled the 1.3.3 EEX rebase,
registered both bridge mods with the peer and received 65 exact slot maps without a new error. Photo
accessory completeness remains experimental.
