# Changelog

## v1.33.1 / source v5.8 / NightCoop 0.2.3 / Equipment-EX 1.3.3 / WEAVE 1.7.0

- Make bridge diagnostics silent by default. Without an opt-in flag the CET module does not print to the console or open, create or write `photo-receiver.log`, and the REDS bridge skips building its diagnostic report strings on each photo apply pass.
- Enable verbose diagnostics by creating an empty `debug.flag` file next to `bin/x64/plugins/cyber_engine_tweaks/mods/NightCoopPhotoHairClock/init.lua` and restarting or reloading the mod. While the file exists, the v5.6 console output and `photo-receiver.log` lines return, including the 15-second SDK delivery statistics and per-actor apply reports.
- The REDS apply path takes a per-actor verbose setting from that flag. When quiet, report-only work is skipped; slot planning, attachment repair, rollback, pose-edit refresh and transaction behavior are unchanged.
- Remove the one-time `NightCoopSdk.Log` registration message and the received-photo `SetupInventory` `FTLog` lines.
- Wire protocol, registration identifiers (`0.2.3-port.1`, `0.2.3-photo.5.6`) and peer compatibility are unchanged from v1.33.0.
- The v1.33.1 scripts compile with zero errors with WEAVE 1.7.0, in standard mode, and in a minimal standard setup without RedFunctions. The Lua protocol, pose-refresh and debug-gate checks pass. This release has not been run in game or in co-op yet; the in-game results for this bridge so far come from v1.32.x on NightCoop 0.2.2.
- An existing `photo-receiver.log` from an older version is not deleted by the package and can be removed manually.

## v1.33.0 / source v5.8 / NightCoop 0.2.3 / Equipment-EX 1.3.3 / WEAVE 1.7.0

- Port the native patch to NightCoop 0.2.3-beta (game 2.51). Input SHA256 `278F6BD3...`, patched SHA256 `E4103110...`, patched size `32178688` bytes.
- Rebuild the configured-outfit reader for the recompiled function and its new script runtime targets.
- Simplify the caller patch to a single block. Every 0.2.3 reader call site already has room for a 16-byte ItemID, so the output buffer is no longer moved.
- Retarget the 54-slot preference leaf to the new name and CRC tables. The unsigned pose-name CRC correction is still required in 0.2.3 and is carried over.
- Report the bridge as `0.2.3-port.1` and the photo bridge as `0.2.3-photo.5.6`. All participants need the same package.
- The v1.33.0 port to NightCoop 0.2.3 has been checked statically and by compile only. The native recipe passes its 21 structural checks and the scripts compile with zero errors with WEAVE 1.7.0, in standard mode, and in a minimal standard setup without RedFunctions. It has not been run in game or in co-op yet. The in-game results for this bridge so far come from v1.32.x on NightCoop 0.2.2.

## v1.32.3 / source v5.8 / NightCoop 0.2.2 / Equipment-EX 1.3.3 / WEAVE 1.7.0

- Merge WEAVE 1.7.0's `EquipmentEx.Global.reds` additions into the bridge Global. The bridge Global now imports `RedFunctions.Api0_17_0` and applies the `RedFunctions.Game250` guard on `HasLongSleeves`, both behind `ModuleExists` checks so standard installations without RedFunctions still compile with the guards off.
- The bridge Global keeps the NightCoop local-player guards and the received-photo `SetupInventory` and `OnItemAddedToSlot` exclusions. The bridge Global must win over Equipment-EX and over WEAVE in both modes; WEAVE 1.7.0 ships its own Global, so installing WEAVE after the bridge overwrites those guards.
- The merged bridge Global is a strict superset of WEAVE 1.7.0's Global: none of the 1.7.0 lines are dropped.
- Compile tests on 2026-12-12: full installed set with WEAVE 1.7.0 and the bridge Global winning, zero errors; full set with WEAVE 1.6.4, zero errors; isolated standard mode without RedFunctions, zero errors; isolated standard mode with RedFunctions, zero errors.
- WEAVE 1.6.4 and 1.7.0 both remain supported. A two-instance photo session on 2026-12-12 with WEAVE 1.7.0 and the merged bridge Global compiled with zero errors, matched both bridge mods over direct LAN and accepted 11 exact photo slot maps with 0 refused. The 2026-12-09 tester co-op run on WEAVE 1.6.4 remains the broader WEAVE co-op confirmation.

## v1.32.2 / source v5.8 / NightCoop 0.2.2 / Equipment-EX 1.3.3 / WEAVE 1.7.0

- Add WEAVE 1.7.0 support. The bridge payload scripts are unchanged; the standard setup with WEAVE 1.7.0 installed and the WEAVE mode both compile with the game's redscript compiler and zero errors. WEAVE 1.6.4 was compile-checked again with zero errors on 2026-12-12.
- WEAVE 1.7.0 keeps the public `GetEquippedItemInSlot`, `RestoreVisualInSlot` and `GetUsedSlots` API and the `WEAVE` module marker used by the bridge.
- WEAVE 1.7.0 now requires RedFunctions for its `RedFunctions.Api0_17_0` import. The bridge does not import or ship RedFunctions.
- WEAVE 1.7.0 adds `EquipmentEx_Api1_6_3.reds`. The bridge does not ship that marker, so the two packages do not duplicate the module.
- WEAVE 1.6.4 remains supported. The WEAVE runtime and co-op confirmation is still the 2026-12-09 WEAVE 1.6.4 run; WEAVE 1.7.0 runtime co-op was not re-validated in this round.
- The v1.32.1 standard photo result from 2026-12-10 remains the last runtime photo confirmation.

## v1.32.1 / source v5.8 / NightCoop 0.2.2 / Equipment-EX 1.3.3 / WEAVE 1.6.4

- Photo mode now shows the partner's head, hair, headwear, masks and face accessories. The bridge repairs TPP item appearances, registers EEX slots on the normal player body records, and stops NightCoop from re-adding the previous face item.
- A pose-menu outfit change now settles as one visible update on the partner. The receiver debounces the sender's intermediate slot maps, removes old outfit pieces on the settled pass, and refreshes headwear in the same frame.
- An intentionally empty photo outfit now clears the partner's outfit instead of falling back to the normal body look.
- The normal partner body now receives the Mask and Wreath EEX slots, so a mask and a technosight no longer collide on `AttachmentSlots.Eyes` in or out of photo mode.
- Tested in a two-instance co-op session on 2026-12-10 with standard Equipment-EX 1.3.3 and NightCoop 0.2.2. The WEAVE 1.6.4 compile test still passes; the v1.32.0 WEAVE co-op result remains the runtime confirmation for that mode.

## v1.32.0 / source v5.8 / NightCoop 0.2.2 / Equipment-EX 1.3.3 / WEAVE 1.6.4

- Add optional WEAVE 1.6.4 support on the current Equipment-EX 1.3.3 and NightCoop 0.2.2 builds. No older mod versions are required.
- The package FOMOD now asks whether WEAVE is installed. Standard mode installs the bridge `EquipmentEx.reds`; WEAVE mode leaves WEAVE's `EquipmentEx.reds` in place.
- The bridge scripts detect the WEAVE module at compile time. WEAVE mode reads configured items through WEAVE's public `GetEquippedItemInSlot` and refreshes vehicles through `RestoreVisualInSlot`. Standard mode keeps the NightCoop additions in the bridge `EquipmentEx.reds`.
- The bridge `EquipmentEx.Global.reds` remains the same in both modes for the received-photo exclusions.
- Both modes compile with the game's redscript compiler. The v1.32 WEAVE mode loaded the game and an existing Equipment-EX 1.3.3 save on 2026-12-08; the earlier startup access violation was a Proton prefix issue, not the bridge. Co-op validation passed on 2026-12-09.
- The v1.31 standard and v1.32 WEAVE co-op tests have both passed.

## v1.31.0 / source v5.7 / NightCoop 0.2.2 / Equipment-EX 1.3.3

- Reproduce the configured-outfit reader for NightCoop 0.2.2-beta (game 2.5). Input SHA256 `962DDC7B...`; patched SHA256 `5EBEA7DE...`; patched size `27265536` bytes.
- Add the executable `.ewex` 54-slot preference leaf at RVA `0x2D9F000`, with the 0.2.2 slot pointer and CRC tables.
- Carry the unsigned UTF-8 pose-name CRC correction to 0.2.2 at file offset `0xE6D0A3`.
- Rebase the Equipment-EX additions onto installed Equipment-EX 1.3.3 instead of replacing it with a 1.2.10 copy.
- Add the 1.3.3 delayed-callback guards and the read-only configured-item helper.
- Update the photo REDS to v5.7 and the Lua controller to v5.6, including `pose_refresh.lua` photo-edit notifications and per-entry slot recovery.
- Keep the normal ArchiveXL 1.28.13 installation. Retire the older ArchiveXL 1.28.6 guard DLL.
- Check in the source tree and add deterministic source bundle and runtime package builders. The repository itself remains source-only; the tested runtime ZIP is a release artifact.
- Static native and Lua checks pass. Live co-op passed on 2026-12-07: both bridge mods registered for the peer, redscript compiled, 65 exact slot maps arrived and no new crash was observed. Photo accessory completeness and the specific curly-apostrophe pose case remain experimental.

## v1.30 / NightCoop 0.2.1 baseline

- Added the item-independent ArchiveXL null-mesh guard and retained the EEX/photo/hair/pose fixes.
- The v1.30 package remains the previous public baseline for users still on NightCoop 0.2.1 and Equipment-EX 1.2.10.

## v5.4 / NightCoop 0.2.0 baseline

- Configured-outfit identity, full 16-byte ItemIDs, exact EX slot mapping, vehicle refresh, photo reconciliation and the UTF-8 pose CRC correction.
