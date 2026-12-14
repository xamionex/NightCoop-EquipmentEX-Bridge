[size=4][b]NightCoop-EquipmentEX-Bridge[/b][/size]
An unofficial compatibility patch for Equipment-EX and NightCoop.

It makes the outfit Equipment-EX has configured visible on the other player, preserves the full item identity and extra-slot placement, and adds the photo-mode handling needed for remote characters.

Current release: [b]v1.32.3[/b] for [b]Cyberpunk 2077 2.5[/b], [b]NightCoop 0.2.2-beta[/b] (protocol 201), [b]Equipment-EX 1.3.3[/b] and optional [b]WEAVE 1.7.0[/b] (1.6.4 also supported).
The photo path is [b]Photo Slot Recovery v5.7[/b] on the REDS side and [b]v5.6[/b] on the Lua side.

[size=4][b]What it does[/b][/size]

- Reads Equipment-EX's configured outfit instead of a camera-dependent visual object.
- Keeps full item identities and recognized final EX placement slots.
- Refreshes the local outfit appearance after vehicle mount, unmount and driver-camera changes.
- Sends exact photo-mode outfit-slot mappings through the NightCoop SDK.
- Recovers photo attachments after pose changes.
- Shows the partner's head, hair, headwear, masks and face accessories in photo mode.
- Applies pose-menu outfit changes as one settled update, including empty outfits.
- Keeps remote photo-character hair simulation running during world freeze.
- Carries the UTF-8 pose-name CRC crash correction.
- Includes the PsyVisor first-person visibility correction.
- Guards delayed outfit callbacks so removed items do not return.
- Works with standard Equipment-EX and with WEAVE's Equipment-EX override.

It does not send clothing meshes or textures between computers.
Every player needs the same NightCoop build, bridge version, Equipment-EX setup and matching cosmetic mods.

[size=4][b]Requirements[/b][/size]

- Cyberpunk 2077 2.5
- NightCoop 0.2.2-beta for game 2.5, protocol 201
- Equipment-EX 1.3.3
- WEAVE 1.7.0 is optional; 1.6.4 also compiles. Install it only if all participants use the same WEAVE setup. WEAVE 1.7.0 additionally requires RedFunctions.
- ArchiveXL
- RED4ext, redscript, TweakXL and Codeware
- Cyber Engine Tweaks for the photo receiver and hair clock

The bridge contains a modified NightCoop 0.2.2 DLL and modified Equipment-EX scripts.
Installing or updating the original mods afterward can overwrite those files.
Check the conflict rules and deploy again.

[size=5][b]Installation[/b][/size]

[size=4][b]Vortex or Amethyst[/b][/size]
1. Fully close Cyberpunk 2077.
2. Install NightCoop 0.2.2-beta, Equipment-EX 1.3.3 and ArchiveXL first. Install WEAVE 1.7.0 first if you use it.
3. Disable older versions of this bridge, older photo-slot packages and any older ArchiveXL package.
4. Install the v1.32.3 ZIP, enable it and deploy. In the FOMOD choose:
  - [b]Standard Equipment-EX (no WEAVE)[/b] if WEAVE is not installed. This installs the bridge [b]EquipmentEx.reds[/b].
  - [b]WEAVE installed[/b] if WEAVE is installed. This leaves WEAVE's [b]EquipmentEx.reds[/b] in place.
5. Resolve conflicts so this bridge wins:
  - IN SHORT: place EEXBridge so it loads: NightCoop -> WEAVE if present -> NightCoop EquipmentEX Bridge
  - Longer explanation:
  - [b]red4ext/plugins/NightCoop/NightCoop.dll[/b] over NightCoop.
  - [b]r6/scripts/EquipmentEx/EquipmentEx.Global.reds[/b] over Equipment-EX and WEAVE.
  - In standard mode, [b]r6/scripts/EquipmentEx/EquipmentEx.reds[/b] over Equipment-EX.
  - In WEAVE mode, [b]r6/scripts/EquipmentEx/EquipmentEx.reds[/b] from WEAVE must stay the winner.
6. Keep Equipment-EX 1.3.3 enabled for its other files, including [b]EquipmentEx.Localization.reds[/b].
7. Restart every participating game.

[size=4][b]Manual[/b][/size]
1. Fully close Cyberpunk 2077.
2. Install NightCoop, Equipment-EX and their dependencies first. Install WEAVE if you use it.
3. Back up the files you will replace.
4. Copy the [b][u]contents[/u][/b] of the package's payload folder into the game root, accepting replacements.
  Do not copy payload itself or the fomod folder.
5. If you use standard Equipment-EX, copy the package's [b]r6/scripts/EquipmentEx/EquipmentEx.reds[/b].
  If you use WEAVE, keep WEAVE's [b]EquipmentEx.reds[/b] and do not copy the bridge copy over it.
6. The bridge DLL must replace [b]Cyberpunk 2077\red4ext\plugins\NightCoop\NightCoop.dll[/b].
7. Merge the photo settings below and restart.

The game root is the folder containing bin, r6, archive and red4ext.
Do not extract into a second nested Cyberpunk 2077 folder.

[size=4][b]Photo-mode settings[/b][/size]

Open [b]red4ext\plugins\NightCoop\switches.txt[/b]
Merge these lines into the existing file.
Do not replace your other settings:
[code]photo_live_pause_all = on
photo_double_place = off
photo_double_respawn = off[/code]

[b][size=4]Status and known issues[/size][/b]

The v1.32.1 standard Equipment-EX package passed the two-instance photo test on 2026-12-10:
the partner's head, hair, headwear, mask and technosight appeared, outfit changes settled as one update,
and an empty photo outfit cleared the partner.
The v1.32.3 script set compiles against Equipment-EX 1.3.3, WEAVE 1.6.4 and WEAVE 1.7.0 with the bridge Global winning, and in standard mode with and without RedFunctions, all with zero errors.
The bridge Global now carries WEAVE 1.7.0's RedFunctions additions behind ModuleExists guards, so it must win the EquipmentEx.Global.reds conflict over both Equipment-EX and WEAVE.
The last WEAVE runtime co-op confirmation is the v1.32 package on WEAVE 1.6.4 from 2026-12-09;
a two-instance photo session on 2026-12-12 with WEAVE 1.7.0 and the merged Global compiled with zero errors and accepted 11 exact slot maps with 0 refused.
The v1.32 package also loaded an existing Equipment-EX 1.3.3 save in single-player on 2026-12-08.
The v1.31 standard Equipment-EX package passed the earlier live co-op test on 2026-12-07 and received 65 exact slot maps without a new crash.

This remains an experimental community patch:

- The special spider/visor attachment remains experimental.
- The specific curly-apostrophe pose case remains covered by the earlier 515-case harness.
- Changing the vehicle camera quickly can make cyberware overlay the first-person view.
- Apparel can still disappear at distance because of its own LOD configuration.
  The main bridge does not include a blanket LOD fix.
- Two copies of the same clothing record in different slots are rejected by the current protocol.
- SmartFrames synchronization is not implemented.

[size=4]FAQ[/size]

[b]Do I need WEAVE?[/b]

No. WEAVE is optional. Use the FOMOD's [b]Standard Equipment-EX[/b] option when WEAVE is not installed.
If you use WEAVE 1.7.0 or 1.6.4, every participant should use the same WEAVE setup and choose the [b]WEAVE installed[/b] option.
WEAVE 1.7.0 needs RedFunctions; the bridge itself does not.

[b]Why does the bridge need a newer ArchiveXL?[/b]

The bridge uses the normal ArchiveXL installation and does not replace it. If your ArchiveXL is old (1.28.6), update it.
The old guard DLL is retired; current ArchiveXL releases include the garment-mesh and appearance crash fixes this bridge expects.

[b][size=4]Optional addons[/size][/b]

Wardrobe Catalog and Apparel LOD0 are separate, optional, experimental downloads.
They are not required by this bridge.

If you use Wardrobe Catalog with standard Equipment-EX, let it win the [b]EquipmentEx.reds[/b] conflict over this bridge.
Use either its manual or its Vortex package, not both.

[b][size=4]Unofficial project[/size][/b]

This is an independent community project.
It is not affiliated with or endorsed by the Equipment-EX or NightCoop creators.

Equipment-EX is by Pavel Siberx and is used under its MIT license.
NightCoop, ArchiveXL and Cyberpunk 2077 remain their authors' work.

[b][size=4]Developed with AI assistance.[/size][/b]
Source, native patch recipe and verification files: https://github.com/xamionex/NightCoop-EquipmentEX-Bridge

Verified build: patched NightCoop.dll
SHA256: 5EBEA7DE1D00EB12DF5C60E55F3D5E75C261E18485ACFFA42426C7E472A08B70
