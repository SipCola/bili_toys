"""Generate local viewing aids without changing the source media."""
from pathlib import Path
import re
import subprocess

from PIL import Image, ImageOps, ImageDraw

EXTENSIONS = {
    'images': 'jpg jpeg png webp gif bmp tif tiff avif',
    'videos': 'mp4 webm mov mkv avi m4v flv mpg mpeg',
    'audio': 'mp3 wav ogg flac m4a aac opus wma',
    'models': 'obj stl glb ply',
}
TYPES = {'.'+ext: kind for kind, names in EXTENSIONS.items() for ext in names.split()}
KINDS = [*EXTENSIONS, 'music']

# Also sent to the browser so rejected files need not be uploaded.
SKIP_DIRS = {'__macosx','__pycache__','node_modules','$recycle.bin','system volume information'}
SKIP_PREFIXES = ('.','~$')


def skip_dir(name):
    return name.startswith(SKIP_PREFIXES) or name.casefold() in SKIP_DIRS


def skip_file(path, size):
    return not size or path.name.startswith(SKIP_PREFIXES) or path.suffix.lower() not in TYPES


def kind_for(path, hint=None):
    kind = TYPES.get(path.suffix.lower())
    if not kind:
        raise ValueError('暂不支持该格式：' + path.suffix)
    if hint and kind != hint and not (hint == 'music' and kind == 'audio'):
        raise ValueError('文件格式与所选类型不符')
    return hint or kind


def ffmpeg(path, *options, seek=None):
    import imageio_ffmpeg
    cmd = [imageio_ffmpeg.get_ffmpeg_exe(), '-nostdin', '-hide_banner', '-y',
           '-protocol_whitelist', 'file,pipe']
    if seek is not None:
        cmd += ['-ss', str(seek)]
    result = subprocess.run([*cmd, '-i', str(path), *options], capture_output=True,
                            timeout=120, creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0))
    if options and result.returncode:
        raise ValueError('无法解码媒体，请检查文件是否完整')
    return result.stderr.decode('utf8', 'replace')


def render_model(path, dest):
    import trimesh
    import numpy as np
    mesh = trimesh.load(str(path), force='mesh', skip_materials=True, allow_remote=False)
    if not len(mesh.faces):
        raise ValueError('模型没有可预览的面')
    xyz = mesh.vertices - mesh.bounds.mean(axis=0)
    rot = trimesh.transformations.euler_matrix(.42, -.6, 0)[:3, :3]
    xyz = xyz @ rot.T
    xyz *= 440 / max(1e-6, np.abs(xyz).max() * 2)
    xy = (xyz[:, :2] * [1,-1] + 256).astype(int)
    im = Image.new('RGB', (512,512), '#253143')
    draw = ImageDraw.Draw(im)
    light = np.abs((mesh.face_normals @ rot.T) @ [.3, .6, .7])
    for i in np.argsort(xyz[mesh.faces, 2].mean(axis=1)):
        shade = int(light[i] * 128)
        draw.polygon([tuple(map(int, p)) for p in xy[mesh.faces[i]]],
                     (78+shade, 100+shade, 125+shade))
    im.save(dest/'cover.jpg', quality=90)


def preview(path: Path, kind, dest):
    dest.mkdir(parents=True, exist_ok=True)
    meta = {}
    try:
        if kind == 'images':
            with Image.open(path) as im:
                im = ImageOps.exif_transpose(im)
                meta.update(width=im.width, height=im.height)
                im.thumbnail((960,960))
                im.convert('RGBA').save(dest/'cover.webp', quality=90)
        elif kind == 'models':
            render_model(path, dest)
        else:
            info = ffmpeg(path)
            duration = re.search(r'Duration: (\d+):(\d+):([\d.]+)', info)
            seconds = 0
            if duration:
                h,m,s = map(float, duration.groups())
                seconds = h*3600 + m*60 + s
                meta['duration'] = round(seconds, 3)
            if kind == 'videos':
                size = re.search(r'Video: [^\n]*? (\d+)x(\d+)\b', info)
                if size:
                    meta.update(width=int(size[1]),height=int(size[2]))
                for n,fraction in enumerate((.08, .5, .9) if seconds else (0,)):
                    target = dest/('cover.jpg' if n == 0 else f'frame-{n}.jpg')
                    ffmpeg(path, '-frames:v','1','-vf','scale=800:-2', str(target),
                           seek=round(seconds*fraction, 3))
            if kind != 'videos' or 'Audio:' in info:
                ffmpeg(path, '-vn', '-t','45','-ac','1','-ar','32000','-b:a','96k',str(dest/'listen.mp3'))
                if kind != 'videos':
                    ffmpeg(dest/'listen.mp3','-filter_complex',
                           'showwavespic=s=800x280:colors=0x65dbb4', '-frames:v','1',str(dest/'cover.png'))
        if not any(dest.glob('cover.*')):
            raise ValueError('没有可预览画面')
    except Exception as exc:
        meta['preview_warning'] = str(exc)[:180]
    return meta
