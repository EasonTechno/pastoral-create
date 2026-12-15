#!/usr/bin/env bash
set -euo pipefail
# Verify the public 6.3.0 APK. Requires Android build-tools 35, JDK and Python 3.
file=${1:?Usage: tools/verify-android.sh signed-release.apk}
sig=2716860deef3a41c36f20db86537e588a0dc981400c07321a6acd09faf152233
zipalign -c -P 16 4 "$file"
out=$(apksigner verify --verbose --print-certs "$file")
for scheme in v1 v2 v3; do
  grep -qE "^Verified using ${scheme} scheme .*: true$" <<<"$out"
done
grep -qFx "Signer #1 certificate SHA-256 digest: $sig" <<<"$out"
grep -E '^(Verified using v[123] scheme|Number of signers|Signer #1 certificate (DN|SHA-256))' <<<"$out"
python3 - "$file" <<'PY'
from pathlib import Path
import subprocess, sys, zipfile, struct
apk = Path(sys.argv[1])
def dump(command, *options):
    return subprocess.check_output(['aapt2','dump',command,str(apk),*options], text=True)
info = dump('badging')
print(info.splitlines()[0])
assert info.startswith("package: name='com.clockwork.farm.art' versionCode='64' versionName='6.3.0' ")
for name in ('INTERNET','VIBRATE'):
    assert f"uses-permission: name='android.permission.{name}'" in info
manifest = dump('xmltree','--file','AndroidManifest.xml')
assert 'screenOrientation(0x0101001e)=11' in manifest
assert ':debuggable(' not in manifest
assert 'com.clockwork.farm.art.fileprovider' in manifest
assert 'application-debuggable' not in info
theme = dump('resources')
assert '0x01010586=1' in theme.split('style/GodotAppMainTheme',1)[1].split('resource ',1)[0]
assert '0x0101062c=#ff133439' in theme and 'windowSplashScreenBackground(0x7f030015)=#ff133439' in theme
with zipfile.ZipFile(apk) as z:
    assert not z.testzip()
    files = set(z.namelist())
    assert len(files) == len(z.infolist())
    assert not any('/tests/' in n or n.endswith(('.p12','.keystore','.pass','.jks')) for n in files)
    for n in ('assets/project.binary','assets/src/main.gdc','assets/src/farm.gdc','assets/src/overture.gdc','assets/src/screen_fit.gdc'):
        assert n in files, n
    for abi in ('arm64-v8a','armeabi-v7a','x86_64'):
        libname=f'lib/{abi}/libgodot_android.so'
        binary=z.read(libname)[:4096]
        assert binary[:4]==b'\x7fELF'
        fmt='<IIQQQQQQ' if binary[4]==2 else '<IIIIIIII'
        pos=struct.unpack_from('<Q' if binary[4]==2 else '<I', binary, 32 if binary[4]==2 else 28)[0]
        size,count=struct.unpack_from('<HH',binary,54 if binary[4]==2 else 42)
        headers=[struct.unpack_from(fmt, binary, pos+i*size) for i in range(count)]
        align=min(row[-1] for row in headers if row[0]==1)
        print(f'{abi} ELF minimum PT_LOAD alignment = {align} bytes')
    print(f'{len(files)} APK files verified, userLandscape, both dark launch backgrounds, release manifest.')
PY
