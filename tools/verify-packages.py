#!/usr/bin/env python3
"""Verify exported Godot 4.4.1 desktop and Android archives and embedded pack data.
Usage: python3 verify-packages.py Linux.zip Windows.zip macOS.zip Android.apk ...
"""
import argparse
import hashlib
import plistlib
import struct
import zipfile
from pathlib import Path

def check(ok, message):
    if not ok:
        raise ValueError(message)

def one(seq):
    entry, = seq
    return entry

def pack(data, embedded):
    if embedded:
        check(data[-4:] == b'GDPC', 'missing embedded pack footer')
        length, = struct.unpack_from('<Q', data, len(data)-12)
        check(length > 100 and length < len(data)-12, 'unreasonable pack length')
        data = data[-12-length:-12]
    hdr = struct.unpack_from('<4s5IQ', data)
    check(hdr[:6] == (b'GDPC',2,4,4,1,2 if embedded else 0), 'unexpected pack version')
    count, = struct.unpack_from('<I',data,96)
    check(1 <= count <= 1_000_000, 'unreasonable entry count')
    pos, items = 100, {}
    for _ in range(count):
        size, = struct.unpack_from('<I',data,pos)
        check(0 < size < 16_384, 'unreasonable path length')
        name = data[pos+4:pos+4+size].rstrip(b'\0').decode()
        check(name not in items and '..' not in name.split('/') and not name.startswith(('tests/','/')), 'unexpected path '+name)
        pos += 4 + size
        off, length, digest, flags = struct.unpack_from('<QQ16sI',data,pos)
        pos += 36
        start = off + hdr[-1]
        check(flags == 0 and start+length <= len(data), 'bad bounds '+name)
        contents = data[start:start+length]
        check(hashlib.md5(contents, usedforsecurity=False).digest() == digest, 'corrupt pack item '+name)
        items[name] = hashlib.sha256(contents).hexdigest()
    check('project.binary' in items and pos <= hdr[-1], 'invalid project header')
    return items

def mac_hashes(data, info, resources):
    # Verify the hash tables inside the two ad-hoc code directories.
    check(struct.unpack_from('>II',data) == (0xcafebabe,2), 'expected macOS universal')
    found = set()
    for i in range(2):
        arch, _, off, size, _ = struct.unpack_from('>5I',data,8+20*i)
        found.add(arch)
        binary = memoryview(data)[off:off+size]
        pos, hashes = 32, set()
        for _ in range(struct.unpack_from('<I', binary,16)[0]):
            command, width = struct.unpack_from('<II',binary,pos)
            if command == 0x1d:
                sig, total = struct.unpack_from('<II',binary,pos+8)
                magic, size, count = struct.unpack_from('>3I',binary,sig)
                check(magic == 0xfade0cc0 and size <= total, 'bad macOS signing block')
                for j in range(count):
                    kind, delta = struct.unpack_from('>2I', binary, sig+12+8*j)
                    cd = sig+delta
                    if kind not in (0,0x1000):
                        continue
                    magic, sz, version, flags, index, xid, special, slots, end, n, typ, _, p = struct.unpack_from('>9I4B',binary,cd)
                    check(magic == 0xfade0c02 and index+slots*n <= sz and end <= sig, 'bad macOS code directory')
                    func = {1:hashlib.sha1, 2:hashlib.sha256}[typ]
                    hashes.add(typ)
                    actual = b''.join(func(binary[a:min(a+(1<<p),end)]).digest() for a in range(0,end,1<<p))
                    base = cd+index
                    check(actual == binary[base:base+slots*n], 'macOS executable code hash mismatch')
                    for x, item in [(1,info), (3,resources)]:
                        check(func(item).digest() == binary[base-x*n:base-(x-1)*n], 'macOS metadata hash mismatch')
            pos += width
        check(hashes == {1,2}, 'missing macOS code directory')
    check(found == {0x1000007,0x100000c}, 'expected Intel and Apple Silicon')

def verify(path,version):
    with zipfile.ZipFile(path) as z:
        names = z.namelist()
        check(len(set(names)) == len(names) and z.testzip() is None, 'duplicate or damaged entries')
        if path.suffix.lower() == '.apk':
            check('assets/project.binary' in names and 'AndroidManifest.xml' in names, 'not an Android build')
            check(not any(n.startswith('assets/tests/') for n in names), 'test files in Android build')
            return {n[7:]: hashlib.sha256(z.read(n)).hexdigest() for n in names if n.startswith('assets/')}
        if any(n.endswith('Contents/Info.plist') for n in names):
            prefix = one(n[:-10] for n in names if n.endswith('Contents/Info.plist'))
            info = z.read(prefix+'Info.plist')
            plist = plistlib.loads(info)
            check(plist['CFBundleVersion'] == version == plist['CFBundleShortVersionString'], 'wrong macOS version')
            code = z.read(prefix+'_CodeSignature/CodeResources')
            for name, d in plistlib.loads(code)['files2'].items():
                check(hashlib.sha256(z.read(prefix+name)).digest() == d['hash2'], 'resource hash mismatch '+name)
            program = prefix+'MacOS/'+plist['CFBundleExecutable']
            check((z.getinfo(program).external_attr >> 16) & 0o111, 'macOS binary is not executable')
            mac_hashes(z.read(program), info, code)
            return pack(z.read(one(n for n in names if n.endswith('.pck'))),False)
        name = one(n for n in names if n.endswith(('.exe','.x86_64')))
        exe = z.read(name)
        if name.endswith('.exe'):
            check(exe[:2] == b'MZ' and version.encode('utf-16-le') in exe, 'missing Windows version')
        else:
            check(exe[:5] == b'\x7fELF\x02' and (z.getinfo(name).external_attr >> 16) & 0o111, 'invalid Linux executable')
        return pack(exe, True)

if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('--version', default='6.1.0')
    ap.add_argument('zips', type=Path, nargs='+')
    ap.add_argument('--scripts', nargs='*',default=[])
    args = ap.parse_args()
    reference = None
    for path in args.zips:
        items = verify(path, args.version)
        scripts = {k:v for k,v in items.items() if k.endswith('.gdc')}
        check(scripts, 'no game scripts in '+str(path))
        for required in args.scripts:
            check(required in scripts, 'missing '+required)
        check(reference is None or scripts == reference, 'different script packs')
        reference = scripts
        print(path, len(items), 'checked files,', len(scripts), 'compiled scripts')
