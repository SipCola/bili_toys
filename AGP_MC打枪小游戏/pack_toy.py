"""After exporting preset Toy, run python pack_toy.py from this directory."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import json

root = Path(__file__).resolve().parent
web = root/'project/web'
out = root/'release/toy'
package = out.parent/'BlockGunner-Toy.zip'
config = dict(args=[], canvasResizePolicy=1, executable='index', focusCanvas=False,
              gdextensionLibs=[], ensureCrossOriginIsolationHeaders=False,
              fileSizes={name:(out/name).stat().st_size for name in ('index.pck','index.wasm')})
files = ['index.js','index.wasm','index.pck','index.audio.worklet.js','index.audio.position.worklet.js']
for name in ['index.html','toy.js','toy.css','farm.png','face.png','boot.js']:
    content = (web/name).read_bytes()
    if name == 'boot.js':
        content = content.replace(b'CONFIG_JSON',json.dumps(config).encode())
    (out/name).write_bytes(content)
    files.append(name)
(out/'OFL.txt').write_bytes((root/'project/OFL.txt').read_bytes())
files.append('OFL.txt')
with ZipFile(package,'w',ZIP_DEFLATED,compresslevel=9) as z:
    for name in files:
        z.write(out/name,name)
with ZipFile(package) as z:
    assert not z.testzip() and 'index.html' in z.namelist()
assert package.stat().st_size < 50000000
print(package.name, package.stat().st_size, 'bytes', len(files),'files')


# Keep the three upload fields separate from the game contents.
delivery = out.parent/'上传材料'
delivery.mkdir(exist_ok=True)
for src in [package, root/'promo/toy/cover.png', root/'promo/toy/icon.png', root/'发布说明.md']:
    (delivery/src.name).write_bytes(src.read_bytes())

