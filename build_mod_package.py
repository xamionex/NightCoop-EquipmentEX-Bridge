"""Build the Amethyst/Vortex bridge package from the checked-in source.

The package contains the patched NightCoop 0.2.3 DLL, the bridge scripts and
the runtime docs. It does not contain the stock NightCoop archive or any
ArchiveXL DLL. The output ZIP is a release artifact, not a repository file.
"""
from pathlib import Path
import argparse
import hashlib
import json
import shutil
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parent
SRC = ROOT / 'src'
PACKAGING = ROOT / 'packaging'
DEFAULT_VERSION = '1.33.0'
PACKAGE_PREFIX = 'EulaliaWorks NightCoop-EquipmentEX-Bridge-v'
SWITCHES = PACKAGING / 'switches.txt'
DOCS = ['CHANGELOG.md', 'THIRD-PARTY.md', 'VALIDATION.md']
EEX_CORE = 'r6/scripts/EquipmentEx/EquipmentEx.reds'


def sha256(data):
    return hashlib.sha256(data).hexdigest().upper()


def copy_tree(source, target):
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(source, target)


def read(path):
    return path.read_bytes()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--stock-dll', type=Path, required=True,
                        help='official NightCoop 0.2.3 2.51 NightCoop.dll')
    parser.add_argument('--visor-archive', type=Path,
                        help='!EW_PsyVisor_FPP.archive from the v1.30 package')
    parser.add_argument('--output', type=Path,
                        help='output ZIP; default dist/NightCoop-EquipmentEX-Bridge-vVERSION.zip')
    parser.add_argument('--version', default=DEFAULT_VERSION)
    args = parser.parse_args()

    version = args.version
    package_name = PACKAGE_PREFIX + version
    output = args.output or ROOT / 'dist' / ('NightCoop-EquipmentEX-Bridge-v' + version + '.zip')

    sys.path.insert(0, str(SRC / 'native-patch'))
    from apply_native_patch import patched_bytes

    recipe = json.loads((SRC / 'native-patch' / 'core-port-manifest.json').read_text())
    stock = args.stock_dll.read_bytes()
    patched = patched_bytes(stock, recipe)
    source_hash = sha256(stock)
    patched_hash = sha256(patched)
    print('Input DLL:', source_hash)
    print('Patched DLL:', patched_hash)

    with tempfile.TemporaryDirectory(prefix='nightcoop-eex-') as temporary:
        package = Path(temporary)
        payload = package / 'payload'

        copy_tree(SRC / 'bin/x64/plugins/cyber_engine_tweaks/mods/NightCoopPhotoHairClock/init.lua',
                  payload / 'bin/x64/plugins/cyber_engine_tweaks/mods/NightCoopPhotoHairClock/init.lua')
        copy_tree(SRC / 'bin/x64/plugins/cyber_engine_tweaks/mods/NightCoopPhotoHairClock/protocol.lua',
                  payload / 'bin/x64/plugins/cyber_engine_tweaks/mods/NightCoopPhotoHairClock/protocol.lua')
        copy_tree(SRC / 'bin/x64/plugins/cyber_engine_tweaks/mods/NightCoopPhotoHairClock/pose_refresh.lua',
                  payload / 'bin/x64/plugins/cyber_engine_tweaks/mods/NightCoopPhotoHairClock/pose_refresh.lua')
        copy_tree(SRC / 'r6/config/redsUserHints/EquipmentEx.toml',
                  payload / 'r6/config/redsUserHints/EquipmentEx.toml')
        for name in ['EquipmentEx.Global.reds', 'EquipmentEx.reds',
                     'EquipmentExVehicleOutfitFix.reds', 'LICENSE']:
            copy_tree(SRC / 'r6/scripts/EquipmentEx' / name,
                      payload / 'r6/scripts/EquipmentEx' / name)
        for name in ['NightCoopEEXSdk.reds', 'NightCoopEquipmentExSource.reds',
                     'NightCoopPhotoEquipmentEx.reds']:
            copy_tree(SRC / 'r6/scripts' / name, payload / 'r6/scripts' / name)
        (payload / 'red4ext/plugins/NightCoop').mkdir(parents=True, exist_ok=True)
        (payload / 'red4ext/plugins/NightCoop/NightCoop.dll').write_bytes(patched)
        copy_tree(SWITCHES, payload / 'red4ext/plugins/NightCoop/switches.txt')
        if args.visor_archive:
            copy_tree(args.visor_archive,
                      payload / 'archive/pc/mod/!EW_PsyVisor_FPP.archive')
        else:
            print('Warning: no --visor-archive supplied; the FPP visor resource is omitted')

        template_values = {
            'version': version,
            'source_sha256': source_hash,
            'patched_sha256': patched_hash,
        }
        (package / 'README.txt').write_text(
            (PACKAGING / 'README.txt').read_text().format(**template_values))
        (package / 'INSTALLATION.md').write_text(
            (PACKAGING / 'INSTALLATION.md').read_text().format(**template_values))
        for name in DOCS:
            copy_tree(ROOT / name, package / name)

        payload_files = sorted(p for p in payload.rglob('*') if p.is_file())
        payload_rel = [p.relative_to(payload).as_posix() for p in payload_files]

        manifest = {
            'package': package_name,
            'version': version,
            'files': {rel: sha256(p.read_bytes()) for rel, p in zip(payload_rel, payload_files)},
            'game': '2.51',
            'nightcoop': '0.2.3-beta',
            'equipment_ex': '1.3.3',
            'weave': '1.7.0-optional',
            'archive_xl': '1.28.13',
            'native_port': '0.2.3',
            'source_sha256': source_hash,
            'patched_sha256': patched_hash,
            'agent_live_tested': False,
            'item_specific': False,
        }
        (package / 'MANIFEST.json').write_text(json.dumps(manifest, indent=2) + '\n')

        info = (package / 'fomod' / 'info.xml')
        info.parent.mkdir(parents=True, exist_ok=True)
        info.write_text(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<fomod>\n'
            f'  <Name>{package_name}</Name>\n'
            '  <Author>EulaliaWorks</Author>\n'
            f'  <Version>{version}</Version>\n'
            '</fomod>\n')
        required_rel = [rel for rel in payload_rel if rel != EEX_CORE]
        eex_core_source = 'payload\\' + EEX_CORE.replace('/', '\\')
        eex_core_destination = EEX_CORE.replace('/', '\\')
        config = [ '<?xml version="1.0" encoding="utf-8"?>',
                   '<config xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
                   'xsi:noNamespaceSchemaLocation="http://qconsulting.ca/fo3/ModConfig5.0.xsd">',
                   f'  <moduleName>{package_name}</moduleName>',
                   '  <requiredInstallFiles>' ]
        for rel in required_rel:
            source = 'payload\\' + rel.replace('/', '\\')
            destination = rel.replace('/', '\\')
            config.append(f'    <file source="{source}" destination="{destination}" priority="0" />')
        config += [
            '  </requiredInstallFiles>',
            '  <installSteps>',
            '    <installStep name="Equipment-EX variant">',
            '      <optionalFileGroups>',
            '        <group name="Which Equipment-EX setup do you use?" type="SelectExactlyOne">',
            '          <plugins>',
            '            <plugin name="Standard Equipment-EX (no WEAVE)">',
            '              <description>Install the bridge copy of EquipmentEx.reds. Use this when WEAVE is not installed.</description>',
            '              <files>',
            f'                <file source="{eex_core_source}" destination="{eex_core_destination}" priority="0" />',
            '              </files>',
            '              <typeDescriptor><type name="Recommended"/></typeDescriptor>',
            '            </plugin>',
            '            <plugin name="WEAVE installed">',
            '              <description>Do not install the bridge copy. Use the EquipmentEx.reds bundled with WEAVE 1.7.0 or 1.6.4. The bridge scripts detect WEAVE and use its public outfit API.</description>',
            '              <files />',
            '              <typeDescriptor><type name="Optional"/></typeDescriptor>',
            '            </plugin>',
            '          </plugins>',
            '        </group>',
            '      </optionalFileGroups>',
            '    </installStep>',
            '  </installSteps>',
            '</config>', '']
        (package / 'fomod' / 'ModuleConfig.xml').write_text('\n'.join(config))

        output.parent.mkdir(parents=True, exist_ok=True)
        with zipfile.ZipFile(output, 'w', compression=zipfile.ZIP_DEFLATED,
                             compresslevel=9) as archive:
            for path in sorted(p for p in package.rglob('*') if p.is_file()):
                relative = path.relative_to(package).as_posix()
                entry = zipfile.ZipInfo(relative, date_time=(1980, 1, 1, 0, 0, 0))
                entry.compress_type = zipfile.ZIP_DEFLATED
                entry.external_attr = 0o644 << 16
                archive.writestr(entry, path.read_bytes())

        with zipfile.ZipFile(output) as archive:
            names = set(archive.namelist())
            for rel, digest in manifest['files'].items():
                if sha256(archive.read('payload/' + rel)) != digest:
                    raise SystemExit('payload hash mismatch: ' + rel)
            for required in ['fomod/info.xml', 'fomod/ModuleConfig.xml', 'MANIFEST.json']:
                if required not in names:
                    raise SystemExit('missing package file: ' + required)

    print('Built', output)
    print('SHA256', sha256(output.read_bytes()))
    print('Payload files', len(payload_files))


if __name__ == '__main__':
    main()
