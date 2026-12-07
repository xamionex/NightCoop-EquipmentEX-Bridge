# Installation

This is the NightCoop 0.2.2-beta / Equipment-EX 1.3.3 bridge package v{version}
for Cyberpunk 2077 2.5. It contains a modified NightCoop core DLL and is not a
purely SDK-based addon.

## Requirements

- Cyberpunk 2077 2.5
- NightCoop 0.2.2-beta for game 2.5, protocol 201
- Equipment-EX 1.3.3 and its dependencies
- ArchiveXL 1.28.13
- RED4ext, redscript, TweakXL, Codeware and Cyber Engine Tweaks

Every participant must use the same NightCoop build, this bridge package and
matching cosmetic files.

## Amethyst

1. Close the game.
2. Install this ZIP and enable it. Disable the older v1.30 bridge package first.
3. Let the bridge win `red4ext/plugins/NightCoop/NightCoop.dll` over the stock
   NightCoop 0.2.2 file. The bridge DLL is the patched 0.2.2 build.
4. Let the bridge win `r6/scripts/EquipmentEx/EquipmentEx.reds` and
   `r6/scripts/EquipmentEx/EquipmentEx.Global.reds` over Equipment-EX. Keep
   Equipment-EX 1.3.3 enabled for its other files.
5. Do not enable the older ArchiveXL 1.28.6 guard package. This package does
   not ship an ArchiveXL DLL. Keep the normal ArchiveXL 1.28.13 installation.
6. Deploy Mods. Fully restart the game.

## Manual

Close the game. Back up the files you replace. Copy the contents of `payload`
into the game root, accepting replacements. The bridge DLL must replace
`red4ext/plugins/NightCoop/NightCoop.dll`. Keep the normal Equipment-EX 1.3.3
installation and ArchiveXL 1.28.13. Merge `switches.txt` instead of replacing a
personal file.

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

The native recipe reproduces the patched DLL byte-for-byte. The 0.2.2 reader,
caller buffers, 54-slot selector and pose CRC sites were checked against the
stock DLL. The Lua protocol and pose-refresh modules passed 21 LuaJIT checks.
The 2026-12-07 live co-op test loaded the patched DLL, compiled the 1.3.3 EEX
rebase, registered both bridge mods with the peer and received 65 exact slot
maps without a new error. Photo accessory completeness remains experimental.
