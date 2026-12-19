EulaliaWorks NightCoop-EquipmentEX-Bridge v{version}

NightCoop 0.2.3-beta (game 2.51), Equipment-EX 1.3.3 and optional
WEAVE 1.7.0 (1.6.4 also supported). This package contains the patched NightCoop
0.2.3 core DLL, the bridge scripts, the photo REDS v5.7 / Lua v5.6 controller
and, when built with the visor archive, the FPP visor resource.

Requirements
- Cyberpunk 2077 2.51
- NightCoop 0.2.3-beta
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
   - red4ext/plugins/NightCoop/NightCoop.dll over NightCoop 0.2.3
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
The bundled NightCoop.dll is the statically verified 0.2.3 port.
Input 2.51 stock SHA256: {source_sha256}
Patched SHA256: {patched_sha256}
Do not apply this package over NightCoop 2.31 or another build.

Logging
Bridge diagnostics are off by default. v1.33.1 prints nothing to the CET
console and does not create or write photo-receiver.log. To enable verbose
logging, create an empty file named debug.flag next to
bin/x64/plugins/cyber_engine_tweaks/mods/NightCoopPhotoHairClock/init.lua and
restart the game or reload the mod. Remove debug.flag and restart or reload to
disable logging again. An existing photo-receiver.log from an older version is
not deleted automatically and can be removed manually.

Status
The v1.33.0 port to NightCoop 0.2.3 and the v1.33.1 logging change have been checked statically and by compile only. The native recipe passes its 21 structural checks and the scripts compile with zero errors with WEAVE 1.7.0, in standard mode, and in a minimal standard setup without RedFunctions. The Lua protocol, pose-refresh and debug-gate checks pass. It has not been run in game or in co-op yet. The in-game results for this bridge so far come from v1.32.x on NightCoop 0.2.2.
The specific curly-apostrophe pose case and the special spider/visor
attachment remain experimental.

The package contains a modified NightCoop core DLL. It is an overlay for an
existing NightCoop, Equipment-EX and optional WEAVE installation, not a
dependency installer. Equipment-EX is by Pavel Siberx, MIT. Keep the normal
licenses and notices.
