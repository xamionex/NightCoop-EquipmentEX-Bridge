"""Verify the pinned NightCoop 0.2.3 port recipe and output structure.

Uses the standard library only. Supply the stock DLL; the script reproduces the
patched output in memory, then checks the PE section table, patch sites and the
54 slot names. No game files are touched.
"""
from pathlib import Path
import argparse
import hashlib
import json
import struct
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from apply_native_patch import patched_bytes


def u16(data, off):
    return struct.unpack_from('<H', data, off)[0]


def u32(data, off):
    return struct.unpack_from('<I', data, off)[0]


class Image:
    def __init__(self, data):
        self.data = data
        self.base = u32(data, 0x3c)
        pe = self.base
        self.sections = []
        self.number = u16(data, pe + 6)
        opt = pe + 24
        table = opt + u16(data, pe + 20)
        for index in range(self.number):
            header = table + index * 40
            name = data[header:header + 8].rstrip(b'\0').decode('ascii', 'replace')
            self.sections.append({
                'name': name,
                'virtual_size': u32(data, header + 8),
                'virtual_address': u32(data, header + 12),
                'raw_size': u32(data, header + 16),
                'raw_offset': u32(data, header + 20),
                'characteristics': u32(data, header + 36),
            })
        self.size_of_code = u32(data, opt + 4)
        self.size_of_image = u32(data, opt + 56)

    def section(self, name):
        for section in self.sections:
            if section['name'] == name:
                return section
        raise AssertionError('missing section ' + name)

    def offset(self, va):
        for section in self.sections:
            start = 0x180000000 + section['virtual_address']
            if start <= va < start + max(section['virtual_size'], section['raw_size']):
                return section['raw_offset'] + va - start
        raise AssertionError('VA outside image: ' + hex(va))

    def bytes_at(self, va, length):
        offset = self.offset(va)
        return self.data[offset:offset + length]


def call_target(blob, file_offset, va_at_file_offset):
    assert blob[file_offset] == 0xE8
    rel = struct.unpack_from('<i', blob, file_offset + 1)[0]
    return va_at_file_offset + 5 + rel


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('input', type=Path)
    parser.add_argument('--json', type=Path)
    args = parser.parse_args()
    source = args.input.read_bytes()
    recipe = json.loads((Path(__file__).parent / 'core-port-manifest.json').read_text())
    patched = patched_bytes(source, recipe)
    image = Image(patched)
    checks = []

    def check(name, condition):
        checks.append({'name': name, 'ok': bool(condition)})
        if not condition:
            raise AssertionError(name)

    check('source sha256', hashlib.sha256(source).hexdigest().upper() == recipe['source_sha256'])
    check('patched sha256', hashlib.sha256(patched).hexdigest().upper() == recipe['patched_sha256'])
    check('seven sections', image.number == 7)
    check('size of code', image.size_of_code == 0x13EEE00)
    check('size of image', image.size_of_image == 0x32BC000)
    ewex = image.section('.ewex')
    check('ewex virtual size', ewex['virtual_size'] == 0x70)
    check('ewex raw size', ewex['raw_size'] == 0x200)
    check('ewex raw offset', ewex['raw_offset'] == 0x1EB0000)
    check('ewex executable', ewex['characteristics'] == 0x60000020)

    def call_at(va):
        return call_target(patched, image.offset(va), va)

    check('reader call 1', call_at(0x1808ECF75) == 0x180158A10)
    check('reader call 2', call_at(0x1808ECFA5) == 0x180191FD0)
    check('reader call 3', call_at(0x1808ECFEB) == 0x180181620)
    check('reader epilogue jump', image.bytes_at(0x1808ECFF0, 5) == bytes.fromhex('E90B010000'))
    check('selector call', call_at(0x1808E74AA) == 0x1832BB000)
    check('pose crc', image.bytes_at(0x181046E13, 4) == bytes.fromhex('410FB609'))
    check('caller identity load', image.bytes_at(0x1808E126A, 5) == bytes.fromhex('0F10742438'))
    check('caller block jump', image.bytes_at(0x1808E126F, 5) == bytes.fromhex('E927010000'))

    pointer_table = 0x181696D20
    names = []
    for index in range(54):
        pointer = struct.unpack_from('<Q', image.bytes_at(pointer_table + index * 8, 8), 0)[0]
        raw = image.bytes_at(pointer, 64).split(b'\0', 1)[0]
        names.append(raw.decode('ascii'))
    check('54 slot names', len(names) == 54)
    check('first slot', names[0] == 'OutfitSlots.Head')
    check('last slot', names[-1] == 'OutfitSlots.BodyOuter')
    crc_first = image.bytes_at(0x1816967B0, 8)
    check('crc table', crc_first == bytes.fromhex('0000000096300777'))

    result = {
        'success': True,
        'source_sha256': recipe['source_sha256'],
        'patched_sha256': recipe['patched_sha256'],
        'checks': len(checks),
        'sections': image.number,
        'slot_names': len(names),
        'live_tested': False,
        'check_list': checks,
    }
    text = json.dumps(result, indent=2)
    print(text)
    if args.json:
        args.json.write_text(text + '\n')


if __name__ == '__main__':
    main()
