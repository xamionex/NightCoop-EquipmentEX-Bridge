# Validation

## Reproducible native recipe

- Input: stock NightCoop 0.2.3-beta 2.51 `NightCoop.dll`.
- Input SHA256: `278F6BD3969E8D11FC5C784628F94D6E20813D7FB9A49D286EBF5271BF0F4871`.
- Output SHA256: `E4103110627B23F1226F60819E812D5C78205E4B96B322E6350B974653CDFA24`.
- Input size: `32178176` bytes. Output size: `32178688` bytes.
- `apply_native_patch.py` reproduces the output byte for byte from the pinned input. It verifies every original range, rejects overlaps, appends the `.ewex` raw data and checks the final hash before writing.

## Static native checks

- Reader body at `0x1808ECF4A` calls `0x180158A10`, `0x180191FD0` and `0x180181620`, then jumps to the stock epilogue at `0x1808ED100`.
- Main caller block at `0x1808E126A` loads the 16-byte ItemID and jumps to `0x1808E139B`.
- The other reader call sites in `0x1808E3540` and `0x1808F0360` were inspected. Each output buffer has 16 free bytes.
- Selector call at `0x1808E74AA` targets `.ewex` at `0x1832BB000`.
- The 54 slot names and the CRC32 table are identical to 0.2.2. The pointer table is at `0x181696D20` and the CRC32 table at `0x1816967B0`.
- PE section table: seven sections, `.ewex` virtual size `0x70`, raw size `0x200`, raw offset `0x1EB0000`, characteristics `0x60000020`.
- Pose CRC load at file offset `0x1046213` is `41 0F B6 09`.

## 0.2.3 compile test

- Date: 2026-12-19, game `engine/tools/scc.exe` under Wine on temporary copies of the installed scripts plus the NightCoop 0.2.3 plugin and flight scripts.
- Full installed set with WEAVE 1.7.0 and the bridge Global: zero errors.
- Full installed set with the bridge `EquipmentEx.reds` and without WEAVE: zero errors.
- Minimal standard set with Codeware, ArchiveXL and TweakXL, without WEAVE or RedFunctions: zero errors.
- v1.33.1 re-check after the logging changes: the same three configurations each compiled with `Compilation complete` and zero errors.
- No 0.2.3 build has been run in game yet. The runtime sections below are from NightCoop 0.2.2.

## Lua checks

- LuaJIT 2.1 exercised the actual `protocol.lua`, `pose_refresh.lua` and `init.lua` modules: 35 checks, 0 failures.
- Protocol and pose refresh covered encode/decode roundtrip, malformed payloads, duplicate slots, duplicate items, zero lengths, oversize payload, candidate selection, quiet gate, token generation, stale-sequence rejection and two-pass refresh scheduling.
- The debug gate covered `init.lua` with and without `debug.flag`: without the flag there is no print, no `photo-receiver.log` open or write and the tracked actor receives the false verbose setting; with the flag the startup message is printed, `photo-receiver.log` is opened in append mode and the tracked actor receives the true verbose setting.

## WEAVE compile test

- Compiler: the game's `engine/tools/scc.exe`, run outside the game against a temporary copy of `r6/scripts` and the plugin scripts.
- Standard mode: bridge `EquipmentEx.reds` plus Equipment-EX 1.3.3. Compilation complete.
- WEAVE mode: WEAVE `EquipmentEx.reds` plus the bridge scripts. Compilation complete.
- The WEAVE mode uses WEAVE's public `OutfitSystem.GetEquippedItemInSlot` and `RestoreVisualInSlot`; the standard mode uses the bridge `NightCoopReadConfiguredItem` and `ReapplyOutfitAfterVehicleChange`.

### WEAVE 1.7.0 compile test

- Date: 2026-12-12.
- Compiler: the same game `engine/tools/scc.exe`, run with Wine against the base game script cache and a temporary copy of the installed `r6/scripts` set plus the plugin scripts.
- Baseline: the installed script set with WEAVE 1.6.4 compiled with zero errors, matching the in-game redscript log before the test.
- WEAVE 1.6.4 re-check: WEAVE 1.6.4 `EquipmentEx.reds` plus the bridge scripts and bridge `EquipmentEx.Global.reds` compiled with zero errors on 2026-12-12.
- Standard setup with WEAVE 1.7.0 installed: WEAVE 1.7.0 `WEAVE`, `EquipmentEx.reds`, `EquipmentEx_Api1_6_3.reds` and storage files plus the bridge scripts and bridge `EquipmentEx.Global.reds`. Zero errors.
- WEAVE mode: WEAVE 1.7.0 `EquipmentEx.reds` and `EquipmentEx.Global.reds` plus the bridge scripts. Zero errors.
- No bridge source changes were needed for the 1.7.0 compatibility check. Both versions keep the public `GetEquippedItemInSlot`, `RestoreVisualInSlot`, `GetUsedSlots`, `IsActive`, `IsOutfitSlot`, `GetOutfitSlots` and `GetInstance` API and the `WEAVE` module marker. WEAVE 1.6.4 was compile-checked again on 2026-12-12 with zero errors.
- WEAVE 1.7.0 now ships `EquipmentEx_Api1_6_3.reds`; the bridge does not ship it, so the packages do not duplicate the module.
- WEAVE 1.7.0 requires RedFunctions for its unguarded `RedFunctions.Api0_17_0` import in `EquipmentEx.Global.reds`.
- The bridge Global must win over WEAVE's Global in WEAVE mode. WEAVE 1.6.4 shipped no Global; 1.7.0 does, so an install that puts WEAVE after the bridge drops the bridge's received-photo guards.
- v1.32.3 merges the 1.7.0 Global-only additions into the bridge Global: the `RedFunctions.Api0_17_0` import and the `RedFunctions.Game250` guard on `HasLongSleeves`, both behind `ModuleExists` checks. The merged bridge Global is a strict superset of WEAVE 1.7.0's Global.
- Compile matrix on 2026-12-12, all zero errors: full installed set with WEAVE 1.7.0 and the merged bridge Global winning; full installed set with WEAVE 1.6.4; isolated standard mode without WEAVE and without RedFunctions; isolated standard mode with RedFunctions.
- The 1.7.0 archive replaces the installed WEAVE files and adds `archive/pc/mod/WEAVE.archive`; the repository does not install these files.
- WEAVE single-player runtime load passed on 2026-12-08: the game started and loaded an existing Equipment-EX 1.3.3 save after the Proton prefix was reset. The earlier startup access violation was a prefix issue, not the bridge.
- WEAVE runtime co-op was confirmed working by a tester on 2026-12-09 on WEAVE 1.6.4. WEAVE 1.7.0 runtime co-op with the merged bridge Global is not yet validated.

## WEAVE runtime load test

- Date: 2026-12-08, WEAVE 1.6.4.
- Setup: WEAVE 1.6.4 `EquipmentEx.reds`, bridge `EquipmentEx.Global.reds` and bridge scripts, Equipment-EX 1.3.3 with its dependencies.
- Result: the game started and loaded an existing Equipment-EX 1.3.3 save. The earlier access violation at startup was caused by a stale Proton prefix and disappeared after the prefix was reset.
- Bridge registration: `eulaliaworks.eex_bridge` `0.2.2-port.2`; photo registration `0.2.2-photo.5.6`.
- The later co-op test confirmed the WEAVE package works in multiplayer. Detailed slot-map, photo and vehicle metrics for that run were not captured in this repository.

## WEAVE live co-op test

- Date: 2026-12-09, WEAVE 1.6.4.
- Result: tester confirmed the v1.32 WEAVE package works in co-op.
- Detailed peer handshake, slot-map counts, photo metrics and crash-log metrics for this run were not captured in this repository.
- WEAVE 1.7.0 with the merged bridge Global passed a two-instance runtime test on 2026-12-12; see below.

## WEAVE 1.7.0 merged-Global runtime test

- Date: 2026-12-12, two-instance double session.
- Setup: WEAVE 1.7.0 `EquipmentEx.reds`, the merged bridge `EquipmentEx.Global.reds` winning the conflict, bridge scripts, Equipment-EX 1.3.3 and NightCoop 0.2.2-beta.
- Redscript: compilation complete with zero errors at 04:32:27.
- Co-op: the guest joined over a direct LAN connection (4 ms); `eulaliaworks.eex_bridge` `0.2.2-port.2` and `eulaliaworks.eex_photo` `0.2.2-photo.5.6` matched on the peer.
- Photo receiver: exact slot maps accepted (7 EX items in the tested map), photo component attached, 11 slot maps accepted cumulatively, 0 refused; the photo bridge sent 29 and received 14 messages.
- Unload was clean at 04:34 and no new crash was observed.

## Photo-mode live co-op test

- Date: 2026-12-10, final test15 package, two local Cyberpunk 2077 2.5 instances.
- Mode: standard Equipment-EX 1.3.3 (no WEAVE). The WEAVE 1.6.4 package still compiles; its last runtime co-op confirmation remains 2026-12-09.
- Result: the partner's head, hair, headwear, mask and technosight appeared on the received photo double. Pose-menu outfit changes settled as one visible update. An empty photo outfit cleared the partner. The normal partner body also showed the BLU mask outside photo mode.
- Receiver status examples: `partner slots 77; mask true; wreath true`; `head ok ...&TPP` or `head ok unreadable`; `headgear [OutfitSlots.Head ok ...&TPP ...]`; `settled true`; `headwear removed ...; stale removed ...`.
- The final test used the same native DLL hash and 14-file payload as the release package.

## Live co-op test

- Date: 2026-12-07. This is the v1.31 standard Equipment-EX run.
- Deployed `NightCoop.dll` SHA256: `5EBEA7DE1D00EB12DF5C60E55F3D5E75C261E18485ACFFA42426C7E472A08B70`.
- NightCoop log: `eulaliaworks.eex_bridge` registered as `0.2.2-port.1`; `eulaliaworks.eex_photo` registered as `0.2.2-photo.5.6`.
- Peer handshake: peer 1 reported both bridge mods, so SDK data was routed between participants.
- Redscript: `redscript_rCURRENT.log` reports compilation complete with the Equipment-EX 1.3.3 files and the bridge scripts.
- Photo receiver: 65 exact slot maps received, with 2 to 7 EX items per map. No rejected payload or error entries in the tested session.
- No new crash was observed in the tested session.

## Remaining limitations

- The head, hair, headwear, mask and technosight path passed the v1.32.1 photo test; the special spider/visor attachment remains experimental.
- The specific curly-apostrophe pose case remains covered by the earlier 515-case harness, not by this session.
- Photo-edit notifications were not exercised in this session (`photo-receiver.log` recorded zero NCR1 edit pulses).
- The v1.32 WEAVE co-op path passed a tester confirmation on 2026-12-09 on WEAVE 1.6.4. Detailed metrics for that run were not captured in this repository. WEAVE 1.7.0 with the merged bridge Global passed a two-instance photo session on 2026-12-12.
- WEAVE mode uses WEAVE's delayed-callback behavior. The NightCoop delayed-callback guards are part of the standard Equipment-EX file only. WEAVE 1.7.0 additionally requires RedFunctions; the bridge does not import it.
- These checks do not establish every outfit, animation, gender combination, player count or third-party mod.
