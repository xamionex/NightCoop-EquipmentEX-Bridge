"""Build the deterministic public source ZIP from src/ and the root docs.

The ZIP contains the scripts, native patch recipe, verification data and docs.
It never contains a NightCoop, ArchiveXL or other third-party DLL.
"""
from pathlib import Path
import hashlib
import json
import zipfile

ROOT = Path(__file__).resolve().parent
SRC = ROOT / 'src'
OUT = ROOT / 'NightCoop-EEX-Photo-Port-Source-v5.7-0.2.2.zip'
DOCS = ['README.md', 'HOW-IT-WORKS.md', 'THIRD-PARTY.md', 'CHANGELOG.md', 'VALIDATION.md']


def sha256(data):
    return hashlib.sha256(data).hexdigest().upper()


def collect():
    files = {}
    for path in sorted(SRC.rglob('*')):
        if not path.is_file():
            continue
        if '__pycache__' in path.parts or path.suffix == '.pyc':
            continue
        relative = path.relative_to(SRC).as_posix()
        files[relative] = path.read_bytes()
    for name in DOCS:
        files[name] = (ROOT / name).read_bytes()
    for name, data in files.items():
        lower = name.lower()
        if lower.endswith('.dll') or lower.endswith('.log') or '/logs/' in lower:
            raise SystemExit('Refusing to package a runtime/log file: ' + name)
        if name in ('manifest.json', 'SHA256SUMS.txt'):
            raise SystemExit('Generated names must not be source files: ' + name)
    return files


def main():
    files = collect()
    manifest = [{'file': name, 'sha256': sha256(data)} for name, data in sorted(files.items())]
    files['manifest.json'] = (json.dumps(manifest, indent=2) + '\n').encode()
    sums = ''.join(f'{sha256(data)}  {name}\n' for name, data in sorted(files.items())
                   if name not in ('manifest.json', 'SHA256SUMS.txt'))
    files['SHA256SUMS.txt'] = sums.encode()

    with zipfile.ZipFile(OUT, 'w', compression=zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for name in sorted(files):
            info = zipfile.ZipInfo(name, date_time=(1980, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            info.external_attr = 0o644 << 16
            archive.writestr(info, files[name])

    with zipfile.ZipFile(OUT) as archive:
        names = set(archive.namelist())
        if names != set(files):
            raise SystemExit('ZIP file list mismatch')
        for name, data in files.items():
            if archive.read(name) != data:
                raise SystemExit('ZIP content mismatch: ' + name)

    print('Built', OUT.name)
    print('SHA256', sha256(OUT.read_bytes()))
    print('Files', len(files))


if __name__ == '__main__':
    main()
