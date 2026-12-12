EulaliaWorks NightCoop-EquipmentEX-Bridge v{version}

NightCoop 0.2.2-beta (protocol 201, game 2.5), Equipment-EX 1.3.3 and optional
WEAVE 1.7.0 (1.6.4 also supported). This package contains the patched NightCoop
0.2.2 core DLL, the bridge scripts, the photo REDS v5.7 / Lua v5.6 controller
and, when built with the visor archive, the FPP visor resource.

Requirements
- Cyberpunk 2077 2.5
- NightCoop 0.2.2-beta for game 2.5
- Equipment-EX 1.3.3
- ArchiveXL
- RED4ext, redscript, TweakXL, Codeware and Cyber Engine Tweaks

If you use WEAVE, install WEAVE 1.7.0 (or 1.6.4) and its dependencies first:
Inventory Adjustments Hub, Mod Settings, RedData, RedFileSystem, RedFunctions,
Redscript Configuration Framework and Input Loader. WEAVE 1.7.0 requires
RedFunctions; the bridge itself does not use it.

Amethyst install
1. Close the game.
2. Install this ZIP in Amethyst. The FOMOD asks which Equipment-EX setup you use:
   - Standard Equipment-EX (no WEAVE): installs the bridge copy of
     EquipmentEx.reds.
   - WEAVE installed: does not install the bridge copy. WEAVE's own
     EquipmentEx.reds is used.
3. Disable the older v1.30 bridge package.
4. Let this package win these conflicts:
   - red4ext/plugins/NightCoop/NightCoop.dll over NightCoop 0.2.2
   - r6/scripts/EquipmentEx/EquipmentEx.Global.reds over Equipment-EX and WEAVE
   In standard mode it also wins:
   - r6/scripts/EquipmentEx/EquipmentEx.reds over Equipment-EX
   In WEAVE mode WEAVE must win EquipmentEx.reds over Equipment-EX.
5. Keep Equipment-EX 1.3.3 enabled. Its other files, including Localization,
   stay in place.
6. Do not enable an older ArchiveXL guard package. Keep the normal ArchiveXL
   installation.
7. Deploy Mods and fully restart every participant's game.

switches.txt
The package includes red4ext/plugins/NightCoop/switches.txt with the required
photo settings. If you already have that file, merge these lines instead of
replacing your personal settings:
photo_live_pause_all = on
photo_double_place = off
photo_double_respawn = off

Pinned build
The bundled NightCoop.dll is the statically verified 0.2.2 port.
Input 2.5 stock SHA256: {source_sha256}
Patched SHA256: {patched_sha256}
Do not apply this package over NightCoop 2.31 or another build.

Status
The v1.32.3 scripts compile against Equipment-EX 1.3.3, WEAVE 1.6.4 and
WEAVE 1.7.0 with the bridge Global winning over WEAVE's copy, and in standard
mode with and without RedFunctions, all with zero errors. The bridge Global
now carries WEAVE 1.7.0's RedFunctions additions behind ModuleExists guards.
The WEAVE mode loaded an existing Equipment-EX 1.3.3 save in single-player on
2026-12-08 and was confirmed working in co-op on 2026-12-09 on WEAVE 1.6.4.
A two-instance photo session on 2026-12-12 with WEAVE 1.7.0 and the merged
Global compiled with zero errors and accepted 11 exact slot maps with 0
refused. The v1.32.1 standard photo test on 2026-12-10 verified the partner's
head, hair, headwear, mask and technosight, one-step outfit changes and the
empty outfit. The specific curly-apostrophe pose case and the special
spider/visor attachment remain experimental.

The package contains a modified NightCoop core DLL. It is an overlay for an
existing NightCoop, Equipment-EX and optional WEAVE installation, not a
dependency installer. Equipment-EX is by Pavel Siberx, MIT. Keep the normal
licenses and notices.
