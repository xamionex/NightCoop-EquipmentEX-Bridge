# NightCoop-EquipmentEX-Bridge

Equipment-EX NightCoop Compatibility Bridge.

An unofficial compatibility patch for Equipment-EX and NightCoop.

It makes the outfit Equipment-EX has configured visible on the other player, preserves the full item identity and extra-slot placement, and adds the photo-mode handling needed for remote characters.

Current release: **v1.31** for **Cyberpunk 2077 2.5**, **NightCoop 0.2.2-beta** (protocol 201) and **Equipment-EX 1.3.3**.

The photo path is **Photo Slot Recovery v5.7** on the REDS side and **v5.6** on the Lua side.

## What it does

- Reads Equipment-EX's configured outfit instead of a camera-dependent visual object.
- Keeps full item identities and recognized final EX placement slots.
- Refreshes the local outfit appearance after vehicle mount, unmount and driver-camera changes.
- Sends exact photo-mode outfit-slot mappings through the NightCoop SDK.
- Recovers photo attachments after pose changes.
- Keeps remote photo-character hair simulation running during world freeze.
- Carries the UTF-8 pose-name CRC crash correction.
- Includes the PsyVisor first-person visibility correction.
- Guards delayed outfit callbacks so removed items do not return.

It does not send clothing meshes or textures between computers.

Every player needs the same NightCoop build, bridge version and matching cosmetic mods.

## Requirements

- Cyberpunk 2077 2.5
- NightCoop 0.2.2-beta for game 2.5, protocol 201
- Equipment-EX 1.3.3
- ArchiveXL
- RED4ext, redscript, TweakXL and Codeware
- Cyber Engine Tweaks for the photo receiver and hair clock

The bridge contains a modified NightCoop 0.2.2 DLL and modified Equipment-EX 1.3.3 scripts.

Installing or updating the original mods afterward can overwrite those files.

Check the conflict rules and deploy again.

## Installation

### Vortex or Amethyst

1. Fully close Cyberpunk 2077.
2. Install NightCoop 0.2.2-beta, Equipment-EX 1.3.3 and ArchiveXL first.
3. Disable older versions of this bridge, older photo-slot packages and any older ArchiveXL guard package.
4. Install the v1.31 ZIP, enable it and deploy.
5. Resolve conflicts so this bridge wins:
   - `red4ext/plugins/NightCoop/NightCoop.dll` over NightCoop.
   - `r6/scripts/EquipmentEx/EquipmentEx.reds` over Equipment-EX.
   - `r6/scripts/EquipmentEx/EquipmentEx.Global.reds` over Equipment-EX.
6. Keep Equipment-EX 1.3.3 enabled for its other files, including `EquipmentEx.Localization.reds`.
7. Restart every participating game.

### Manual

1. Fully close Cyberpunk 2077.
2. Install NightCoop, Equipment-EX and their dependencies first.
3. Back up the files you will replace.
4. Copy the contents of the package's `payload` folder into the game root, accepting replacements. Do not copy `payload` itself or the `fomod` folder.
5. The bridge DLL must replace:

   ```text
   Cyberpunk 2077\red4ext\plugins\NightCoop\NightCoop.dll
   ```

6. Merge the photo settings below and restart.

The game root is the folder containing `bin`, `r6`, `archive` and `red4ext`.

Do not extract into a second nested `Cyberpunk 2077` folder.

## Photo-mode settings

Open:

```text
red4ext\plugins\NightCoop\switches.txt
```

Merge these lines into the existing file. Do not replace your other settings:

```ini
photo_live_pause_all = on
photo_double_place = off
photo_double_respawn = off
```

## Status and known issues

The v1.31 package passed a live co-op test on 2026-12-07.

The test used ArchiveXL 1.28.13.

The bridge and photo mods registered for both peers, redscript compiled, 65 exact slot maps arrived and no new crash was observed.

This remains an experimental community patch:

- Photo accessory completeness is not guaranteed. Some headgear and facial accessories can still fail to appear or recover.
- Remote changes can take a few seconds to settle.
- Changing the vehicle camera quickly can make cyberware overlay the first-person view.
- Apparel can still disappear at distance because of its own LOD configuration. The main bridge does not include a blanket LOD fix.
- Two copies of the same clothing record in different slots are rejected by the current protocol.
- SmartFrames synchronization is not implemented.

## FAQ

### Why does the bridge need a newer ArchiveXL?

The bridge uses the normal ArchiveXL installation and does not replace it. If your ArchiveXL is old (1.28.6), update it.

The old guard DLL is retired; current ArchiveXL releases include the garment-mesh and appearance crash fixes this bridge expects.

## Optional addons

Wardrobe Catalog and Apparel LOD0 are separate, optional, experimental downloads. They are not required by this bridge.

If you use Wardrobe Catalog, let it win the `EquipmentEx.reds` conflict over this bridge. Use either its manual or its Vortex package, not both.

## Unofficial project

This is an independent community project. It is not affiliated with or endorsed by the Equipment-EX or NightCoop creators.

Equipment-EX is by Pavel Siberx and is used under its MIT license. NightCoop, ArchiveXL and Cyberpunk 2077 remain their authors' work.

Developed with AI assistance.

Source, native patch recipe and verification files: https://github.com/xamionex/NightCoop-EquipmentEX-Bridge

Verified build: patched `NightCoop.dll` SHA256 `5EBEA7DE1D00EB12DF5C60E55F3D5E75C261E18485ACFFA42426C7E472A08B70`.
