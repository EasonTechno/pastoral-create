"""Fetch original game assets from a fixed upstream revision and verify their SHA-256."""
from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256
from pathlib import Path
import argparse, json, shutil, tempfile
from urllib.parse import quote
from urllib.request import urlopen
ROOT = Path(__file__).resolve().parents[1]
REV = "8173d632010da4c2a35838ac9a682caa00aaa7d5"
BASE = "https://raw.githubusercontent.com/EasonTechno/pastoral-create/" + REV + "/"
def digest(path):
    h = sha256()
    with path.open('rb') as stream:
        for chunk in iter(lambda:stream.read(1024*128), b''):
            h.update(chunk)
    return h.hexdigest()
def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--docs',action='store_true',help='also download documentation images and videos')
    parser.add_argument('--from-dir',type=Path,help='copy files from an unpacked upstream source tree')
    args=parser.parse_args()
    files=json.loads((ROOT/'tools'/'assets.sha256.json').read_text(encoding='utf-8'))
    def fetch(key):
        out = (ROOT/key).resolve()
        if ROOT not in out.parents or not key.startswith(('godot/assets/','docs/')):
            raise ValueError('Unexpected asset path')
        if out.exists():
            if digest(out)==files[key]:return
            raise ValueError('Local file differs, keeping it: '+key)
        out.parent.mkdir(parents=True,exist_ok=True)
        with tempfile.TemporaryDirectory(dir=out.parent) as td:
            tmp=Path(td)/'partial'
            if args.from_dir:
                shutil.copyfile(args.from_dir/key,tmp)
            else:
                with urlopen(BASE+quote(key),timeout=90) as source, tmp.open('wb') as target:
                    shutil.copyfileobj(source,target)
            if digest(tmp)!=files[key]:raise ValueError('Checksum mismatch: '+key)
            if not out.exists():tmp.replace(out)
            print(key,flush=True)
    paths=[k for k in files if args.docs or not k.startswith('docs/')]
    with ThreadPoolExecutor(max_workers=3) as pool:
        list(pool.map(fetch,paths))
    print('Verified',len(paths),'files')
if __name__=='__main__':main()
