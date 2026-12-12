# EulaliaWorks NightCoop-EquipmentEX-Bridge

Current snapshot: Cyberpunk 2077 **2.5**, NightCoop **0.2.2-beta** (protocol 201), bridge package **v1.32.3**, native **0.2.2 port**, photo REDS **v5.7** / Lua **v5.6**, Equipment-EX **1.3.3**, optional WEAVE **1.7.0** (1.6.4 also supported).

The normal Equipment-EX outfit bridge has been confirmed working in co-op on the earlier NightCoop baseline and the 0.2.2 port passed a live co-op test on 2026-12-07. The v1.32 WEAVE package was confirmed working in co-op on 2026-12-09. Hair and pose synchronization have also been confirmed in the tested setup. The v1.32.1 photo path passed a two-instance co-op test on 2026-12-10: the partner's head, hair, headwear, mask and technosight appeared, pose-menu outfit changes settled as one visible update, and an empty photo outfit cleared the partner. The special spider/visor attachment remains experimental.

The port reads Equipment-EX's configured outfit rather than relying on whichever visual ItemObject happens to exist under the active camera. It preserves full item identity, prefers a recognized final EX placement slot, transmits exact photo slot mappings through the SDK, keeps verified remote photo actors simulating while the world remains frozen, and refreshes attachment state after debounced photo-edit notifications. The carried-over native correction still fixes the captured UTF-8 pose-name crash.

**Install requirements:** install the normal NightCoop **0.2.2-beta** build for game 2.5, Equipment-EX **1.3.3**, ArchiveXL, and their dependencies first. This snapshot uses RED4ext, redscript, ArchiveXL, TweakXL, Codeware and Cyber Engine Tweaks. If you use WEAVE, install WEAVE **1.7.0** (or 1.6.4) and its dependencies first, including RedFunctions for 1.7.0. Keep cosmetic mods and their dependencies consistent between participants. Install this port on every participating PC. It does not contain or transfer cosmetic assets.

**Source bundle:** `python3 build_source_zip.py` generates `NightCoop-EEX-Photo-Port-Source-v5.8-0.2.2.zip` locally from the checked-in source tree. The repository itself is source-only and does not commit the ZIP. The generated bundle places the recipe at `native-patch/`; the repository keeps the same files under `src/native-patch/`. With Python 3, from the generated bundle, run:

```sh
python native-patch/apply_native_patch.py PATH_TO_STOCK_NIGHTCOOP_DLL --output NightCoop-0.2.2.dll
python native-patch/verify_native_port.py PATH_TO_STOCK_NIGHTCOOP_DLL
```

Repository users should prefix both paths with `src/`. The recipe accepts only the exact official 0.2.2 2.5 input hash, verifies every original byte range and the final hash, adds the executable `.ewex` section and writes a NEW output file. It does not install anything. The verification script reproduces the output in memory and checks the PE section table, patch sites and 54 slot names. Close the game, back up the existing DLL, manually copy the generated DLL into `red4ext/plugins/NightCoop/` as `NightCoop.dll`, and extract the source bundle's `r6` and `bin` folders into the game. Developers can also apply the JSON patch recipe through their own tooling.

**Runtime package build:** `python3 build_mod_package.py --stock-dll PATH_TO_STOCK_NIGHTCOOP_DLL --visor-archive PATH_TO_EW_PSYVISOR_FPP.archive --output dist/NightCoop-EquipmentEX-Bridge-v1.32.3.zip --version 1.32.3` builds the Vortex/Amethyst ZIP from the checked-in source. The visor archive comes from the v1.30 bridge package or an existing installation. The output is a release artifact and is not committed. Release ZIPs are attached to the GitHub release; the repository itself remains source-only.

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

Required official input DLL SHA256: `962DDC7BB525F8FE54D3E42FC29FCE4C639570C706C8493249C94F675139329E`.
Expected patched DLL SHA256: `5EBEA7DE1D00EB12DF5C60E55F3D5E75C261E18485ACFFA42426C7E472A08B70`.
Input size: `27265024` bytes. Patched size: `27265536` bytes.

**ArchiveXL:** keep the normal current ArchiveXL installation. The older 1.28.6 guard shipped with the v1.30 bridge is retired; do not replace the normal ArchiveXL DLL.

**Known limitations:** photo-mode spider/visor visibility remains experimental until a successful visual test of that attachment. Photo peer association is conservative but heuristic, particularly with more than two players. The protocol rejects duplicate records, so two copies of the same record in different slots are not supported. SmartFrames synchronization is not implemented. General body UV/mesh compatibility, custom animation availability and missing cosmetic assets are outside this patch. WEAVE mode uses WEAVE's delayed-callback behavior; the NightCoop callback guards are part of the standard Equipment-EX file only.

**Validation:** the native recipe reproduces the patched DLL byte-for-byte from the pinned 0.2.2 2.5 input. The 0.2.2 reader, caller buffers, 54-slot selector tables and pose CRC sites were checked against the stock DLL. The Lua protocol and pose-refresh controller passed 21 LuaJIT checks. The v1.32.3 scripts compile against Equipment-EX 1.3.3, WEAVE 1.6.4 and WEAVE 1.7.0 with the bridge Global winning over WEAVE's copy, and in isolated standard mode with and without RedFunctions. The v1.31 standard co-op test loaded the patched DLL, compiled the 1.3.3 EEX rebase, registered the bridge and photo mods with the peer and received 65 exact slot maps without a new error. The v1.32 WEAVE mode loaded the game and an existing Equipment-EX 1.3.3 save on 2026-12-08, and the WEAVE package was confirmed working in co-op on 2026-12-09; both runtime results are from WEAVE 1.6.4. A two-instance photo session on 2026-12-12 with WEAVE 1.7.0 and the merged bridge Global compiled with zero errors, matched both bridge mods over direct LAN and accepted 11 exact slot maps with 0 refused. The v1.32.1 standard photo test on 2026-12-10 verified the partner's head, hair, headwear, mask and technosight, one-step outfit changes and the empty outfit. The special spider/visor attachment and poses outside the tested set are still experimental. The specific curly-apostrophe pose case remains covered by the earlier 515-case harness, not by this session.

There are no log collectors, CMD/PowerShell launchers, personal logs, save files, tattoo edits, cyberware recolors or SDK definition copies in the source bundle. The separate runtime package contains a modified NightCoop core DLL; the public source tree and generated source bundle omit that DLL. The NightCoop SDK license alone must not be presented as a license for the core runtime; redistribution permission for that binary has not been established here.

Equipment-EX is by Pavel Siberx and its MIT notice is retained. NightCoop, ArchiveXL, Cyberpunk and the modding frameworks remain their authors' work. See THIRD-PARTY.md and HOW-IT-WORKS.md.
