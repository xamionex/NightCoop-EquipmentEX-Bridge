# EulaliaWorks NightCoop-EquipmentEX-Bridge

Current snapshot: Cyberpunk 2077 **2.51**, NightCoop **0.2.3-beta**, bridge package **v1.33.1**, native **0.2.3 port**, photo REDS **v5.7** / Lua **v5.6**, Equipment-EX **1.3.3**, optional WEAVE **1.7.0** (1.6.4 also supported).

The v1.33.0 port to NightCoop 0.2.3 and the v1.33.1 logging change have been checked statically and by compile only. The native recipe passes its 21 structural checks and the scripts compile with zero errors with WEAVE 1.7.0, in standard mode, and in a minimal standard setup without RedFunctions. The Lua protocol, pose-refresh and debug-gate checks pass. It has not been run in game or in co-op yet. The in-game results for this bridge so far come from v1.32.x on NightCoop 0.2.2.

The normal Equipment-EX outfit bridge has been confirmed working in co-op on the earlier NightCoop baseline and the 0.2.2 port passed a live co-op test on 2026-12-07. The v1.32 WEAVE package was confirmed working in co-op on 2026-12-09. Hair and pose synchronization have also been confirmed in the tested setup. The v1.32.1 photo path passed a two-instance co-op test on 2026-12-10: the partner's head, hair, headwear, mask and technosight appeared, pose-menu outfit changes settled as one visible update, and an empty photo outfit cleared the partner. The special spider/visor attachment remains experimental.

The port reads Equipment-EX's configured outfit rather than relying on whichever visual ItemObject happens to exist under the active camera. It preserves full item identity, prefers a recognized final EX placement slot, transmits exact photo slot mappings through the SDK, keeps verified remote photo actors simulating while the world remains frozen, and refreshes attachment state after debounced photo-edit notifications. The carried-over native correction still fixes the captured UTF-8 pose-name crash.

**Install requirements:** install the normal NightCoop **0.2.3-beta** build, Equipment-EX **1.3.3**, ArchiveXL, and their dependencies first. This snapshot uses RED4ext, redscript, ArchiveXL, TweakXL, Codeware and Cyber Engine Tweaks. If you use WEAVE, install WEAVE **1.7.0** (or 1.6.4) and its dependencies first, including RedFunctions for 1.7.0. Keep cosmetic mods and their dependencies consistent between participants. Install this port on every participating PC. It does not contain or transfer cosmetic assets.

**Logging:** bridge diagnostics are off by default. v1.33.1 prints nothing to the CET console and does not create or write `photo-receiver.log`. To enable verbose bridge logs, create an empty file named `debug.flag` next to `bin/x64/plugins/cyber_engine_tweaks/mods/NightCoopPhotoHairClock/init.lua` and restart the game or reload the mod. Remove `debug.flag` and restart or reload to return to silence. An existing `photo-receiver.log` from an older version is left in place and can be deleted manually.

**Source bundle:** `python3 build_source_zip.py` generates `NightCoop-EEX-Photo-Port-Source-v5.8-0.2.3.zip` locally from the checked-in source tree. The repository itself is source-only and does not commit the ZIP. The generated bundle places the recipe at `native-patch/`; the repository keeps the same files under `src/native-patch/`. With Python 3, from the generated bundle, run:

```sh
python native-patch/apply_native_patch.py PATH_TO_STOCK_NIGHTCOOP_DLL --output NightCoop-0.2.3.dll
python native-patch/verify_native_port.py PATH_TO_STOCK_NIGHTCOOP_DLL
```

Repository users should prefix both paths with `src/`. The recipe accepts only the exact official 0.2.3 2.51 input hash, verifies every original byte range and the final hash, adds the executable `.ewex` section and writes a NEW output file. It does not install anything. The verification script reproduces the output in memory and checks the PE section table, patch sites and 54 slot names. Close the game, back up the existing DLL, manually copy the generated DLL into `red4ext/plugins/NightCoop/` as `NightCoop.dll`, and extract the source bundle's `r6` and `bin` folders into the game. Developers can also apply the JSON patch recipe through their own tooling.

**Runtime package build:** `python3 build_mod_package.py --stock-dll PATH_TO_STOCK_NIGHTCOOP_DLL --visor-archive PATH_TO_EW_PSYVISOR_FPP.archive --output dist/NightCoop-EquipmentEX-Bridge-v1.33.1.zip --version 1.33.1` builds the Vortex/Amethyst ZIP from the checked-in source. The visor archive comes from the v1.30 bridge package or an existing installation. The output is a release artifact and is not committed. Release ZIPs are attached to the GitHub release; the repository itself remains source-only.

The bridge has two Equipment-EX modes. The FOMOD asks which one you use:

- **Standard Equipment-EX:** the port's `EquipmentEx.reds` and `EquipmentEx.Global.reds` win over Equipment-EX's copies.
- **WEAVE installed:** the port does not install its own `EquipmentEx.reds`; WEAVE's file wins. The port's scripts detect WEAVE, use its public outfit API, and still install `EquipmentEx.Global.reds` for the received-photo checks. The bridge Global must win over WEAVE's copy too. It now carries WEAVE 1.7.0's `RedFunctions.Api0_17_0` import and `RedFunctions.Game250` guard on `HasLongSleeves` behind `ModuleExists` checks, so the 1.7.0 additions are kept without requiring RedFunctions in standard mode.

Keep the rest of the normal Equipment-EX 1.3.3 installation. Do not apply the native offsets to any other NightCoop build.

Merge these three settings into your existing `red4ext/plugins/NightCoop/switches.txt`; the source bundle deliberately does not replace your personal switches file:

```ini
photo_live_pause_all = on
photo_double_place = off
photo_double_respawn = off
```

Required official input DLL SHA256: `278F6BD3969E8D11FC5C784628F94D6E20813D7FB9A49D286EBF5271BF0F4871`.
Expected patched DLL SHA256: `E4103110627B23F1226F60819E812D5C78205E4B96B322E6350B974653CDFA24`.
Input size: `32178176` bytes. Patched size: `32178688` bytes.

**ArchiveXL:** keep the normal current ArchiveXL installation. The older 1.28.6 guard shipped with the v1.30 bridge is retired; do not replace the normal ArchiveXL DLL.

**Known limitations:** photo-mode spider/visor visibility remains experimental until a successful visual test of that attachment. Photo peer association is conservative but heuristic, particularly with more than two players. The protocol rejects duplicate records, so two copies of the same record in different slots are not supported. SmartFrames synchronization is not implemented. General body UV/mesh compatibility, custom animation availability and missing cosmetic assets are outside this patch. WEAVE mode uses WEAVE's delayed-callback behavior; the NightCoop callback guards are part of the standard Equipment-EX file only.

**Validation:** the native recipe reproduces the patched DLL byte for byte from the pinned 0.2.3 2.51 input. The v1.33.1 scripts compile with zero errors with WEAVE 1.7.0, in standard mode, and in a minimal standard setup without RedFunctions; the Lua protocol, pose-refresh and debug-gate checks pass. The v1.33.0 port and v1.33.1 logging change have not been run in game or in co-op yet. The in-game results for this bridge so far come from v1.32.x on NightCoop 0.2.2. The live test history for earlier baselines is in VALIDATION.md.

There are no log collectors, CMD/PowerShell launchers, personal logs, save files, tattoo edits, cyberware recolors or SDK definition copies in the source bundle. The separate runtime package contains a modified NightCoop core DLL; the public source tree and generated source bundle omit that DLL. The NightCoop SDK license alone must not be presented as a license for the core runtime; redistribution permission for that binary has not been established here.

Equipment-EX is by Pavel Siberx and its MIT notice is retained. NightCoop, ArchiveXL, Cyberpunk and the modding frameworks remain their authors' work. See THIRD-PARTY.md and HOW-IT-WORKS.md.
