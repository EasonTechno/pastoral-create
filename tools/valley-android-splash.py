#!/usr/bin/env python3
"""Set the Android launch backdrop in an unsigned Clockwork Farm Godot 4.4.1 export.

Run on the exported APK before zipalign and signing. The source file is never
changed. The Android build-tools aapt2 binary must be on PATH or passed explicitly.
Refuse different templates, signed APKs, existing destinations and partial matches.
"""

import argparse
import os
from pathlib import Path
import re
import struct
import subprocess
import tempfile
import zipfile
import zlib


COLOR = 0xFF133439  # project.godot boot_splash/bg_color, opaque ARGB
TABLE = "resources.arsc"


def require(condition, message):
    if not condition:
        raise ValueError(message)


def item(key, kind, value):
    """A ResTable_map key followed by its eight-byte Res_value."""
    return struct.pack("<IHBBI", key, 8, 0, kind, value)


def style(name_index, parent, *entries):
    return struct.pack("<HHIII", 16, 1, name_index, parent, len(entries)) + b"".join(entries)


def recolor(table):
    # Pin the complete style bags, including their parents and all sibling
    # attributes. A future Android template must be reviewed if either changes.
    default = item(0x7F030015, 2, 0x01010031)  # windowSplashScreenBackground
    android12 = item(0x0101062C, 1, 0x7F0A0001)  # android:windowSplashScreenBackground
    targets = [
        (style(0x10A, 0x7F0C0013, item(0x7F03000E, 2, 0x01010000),
               item(0x7F030013, 1, 0x01080093), item(0x7F030014, 1, 0x7F080000),
               default), default, 0x7F030015),
        (style(0x101, 0x7F0C0012, android12, item(0x7F03000E, 1, 0x7F0C0008),
               item(0x7F030013, 1, 0x7F0A0002)), android12, 0x0101062C),
    ]
    for bag, old, key in targets:
        require(table.count(bag) == table.count(old) == 1,
                f"Unknown or ambiguous Android splash style for {key:#x}")
        replacement = item(key, 0x1C, COLOR)  # TYPE_INT_COLOR_ARGB8
        table = table.replace(bag, bag.replace(old, replacement))
        require(table.count(replacement) == 1, "Unexpected color table after editing")
    return table


def dump(aapt2, kind, apk):
    return subprocess.check_output([aapt2, "dump", kind, str(apk)], text=True)


def check_archive(apk):
    names = apk.namelist()
    require(len(set(names)) == len(names), "Duplicate ZIP entries")
    require({"assets/project.binary", "assets/assets/overture_day.webp.import",
             "AndroidManifest.xml", TABLE}.issubset(names), "Expected the Valley game export")
    require(not any(re.match(r"META-INF/.*\.(RSA|DSA|EC|SF|MF)$", n, re.I)
                    for n in names), "Expected an unsigned APK")
    require(apk.testzip() is None, "Corrupt APK")


def write_copy(source, destination):
    # Preserve every original compressed stream and header, except for the two
    # CRC-32 fields of the uncompressed resource table. No icon files are edited.
    with zipfile.ZipFile(source) as apk:
        check_archive(apk)
        info = apk.getinfo(TABLE)
        require(info.compress_type == zipfile.ZIP_STORED and not info.flag_bits & 9,
                "Unexpected resource table compression or descriptor")
        table = apk.read(TABLE)
        updated = recolor(table)
        data = bytearray(source.read_bytes())
        central = apk.start_dir
        require(data[central - 16:central] != b"APK Sig Block 42", "APK is already signed")
        for entry in apk.infolist():
            require(data[central:central + 4] == b"PK\x01\x02", "Bad central directory")
            name_len, extra_len, comment_len = struct.unpack_from("<HHH", data, central + 28)
            if entry.filename == TABLE:
                break
            central += 46 + name_len + extra_len + comment_len
        local = info.header_offset
        require(data[local:local + 4] == b"PK\x03\x04" and
                struct.unpack_from("<I", data, central + 42)[0] == local and
                data[central + 46:central + 46 + name_len] == TABLE.encode(), "Invalid ZIP offsets")
        start = local + 30 + sum(struct.unpack_from("<HH", data, local + 26))
        require(data[start:start + len(table)] == table and len(table) == len(updated),
                "Resource table mismatch")
        data[start:start + len(table)] = updated
        for pos in (local + 14, central + 16):
            require(struct.unpack_from("<I", data, pos)[0] == info.CRC, "Unexpected CRC-32")
            struct.pack_into("<I", data, pos, zlib.crc32(updated))
        destination.write_bytes(data)
    # Godot removes the optional themed icon file when no monochrome
    # layer is supplied, leaving a dangling resource table reference.
    # Preserve the original launcher art for that alternate lookup too.
    names = apk.namelist()
    standard = "res/mipmap-anydpi-v26/icon.xml"
    themed = "res/mipmap-anydpi-v26/themed_icon.xml"
    if standard in names and themed not in names:
        with zipfile.ZipFile(destination, "a") as bundle:
            bundle.writestr(themed, bundle.read(standard))
        names = names + [themed]
    with zipfile.ZipFile(destination) as verified:
        check_archive(verified)
        require(verified.namelist() == names and verified.read(TABLE) == updated,
                "APK verification failed")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path)
    parser.add_argument("--aapt2", default="aapt2")
    args = parser.parse_args()
    require(not os.path.lexists(args.destination), "Choose a new output path")
    badging = dump(args.aapt2, "badging", args.source)
    require(badging.startswith("package: name='com.clockwork.farm5' "), "Unexpected application ID")
    original = dump(args.aapt2, "resources", args.source)
    with tempfile.TemporaryDirectory(dir=args.destination.parent) as tmp:
        staged = Path(tmp) / "splash.apk"
        write_copy(args.source, staged)
        require(dump(args.aapt2, "badging", staged) == badging, "APK metadata changed")
        result = dump(args.aapt2, "resources", staged)
        before, after = original.splitlines(), result.splitlines()
        changes = [(a.strip(), b.strip()) for a, b in zip(before, after) if a != b]
        expected = [
            ("0x0101062c=@mipmap/icon_background", f"0x0101062c=#{COLOR:08x}"),
            ("windowSplashScreenBackground(0x7f030015)=?0x01010031",
             f"windowSplashScreenBackground(0x7f030015)=#{COLOR:08x}"),
        ]
        require(len(before) == len(after) and changes == expected,
                f"Unexpected aapt2 resource changes: {changes[:4]}")
        os.link(staged, args.destination)
    print(f"Verified both Android launch backgrounds at #{COLOR:08X}")


if __name__ == "__main__":
    main()
