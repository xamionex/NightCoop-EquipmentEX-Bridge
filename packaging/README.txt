EulaliaWorks NightCoop-EquipmentEX-Bridge v{version}

NightCoop 0.2.2-beta (protocol 201, game 2.5) Equipment-EX 1.3.3 port. This
package contains the patched NightCoop 0.2.2 core DLL, the Equipment-EX 1.3.3
bridge scripts, the photo REDS v5.7 / Lua v5.6 controller and, when built with
the visor archive, the FPP visor resource.

Requirements
- Cyberpunk 2077 2.5
- NightCoop 0.2.2-beta for game 2.5
- Equipment-EX 1.3.3
- ArchiveXL 1.28.13
- RED4ext, redscript, TweakXL, Codeware and Cyber Engine Tweaks

Amethyst install
1. Close the game.
2. Install this ZIP in Amethyst and enable it. Disable the older v1.30 bridge
   package first.
3. Let this package win these conflicts:
   - red4ext/plugins/NightCoop/NightCoop.dll over NightCoop 0.2.2
   - r6/scripts/EquipmentEx/EquipmentEx.reds over Equipment-EX
   - r6/scripts/EquipmentEx/EquipmentEx.Global.reds over Equipment-EX
4. Keep Equipment-EX 1.3.3 enabled. Its other files, including Localization,
   stay in place.
5. Do not enable an older ArchiveXL 1.28.6 guard package. This package does not
   ship ArchiveXL; the normal 1.28.13 installation stays.
6. Deploy Mods and fully restart every participant's game.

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
The 2026-12-07 live co-op test passed: both bridge mods registered for the
peer, redscript compiled, 65 exact slot maps arrived and no new crash was
observed. Photo accessory completeness and the specific curly-apostrophe pose
case remain experimental.

The package contains a modified NightCoop core DLL. It is an overlay for an
existing NightCoop and Equipment-EX installation, not a dependency installer.
Equipment-EX is by Pavel Siberx, MIT. Keep the normal licenses and notices.
