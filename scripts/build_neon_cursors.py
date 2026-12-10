#!/usr/bin/env python3
"""Recolor Bibata's complete Xcursor set; retain sizes, hotspots, frames and aliases."""
from pathlib import Path
import struct
import tarfile
import tempfile
import shutil

ROOT = Path(__file__).resolve().parents[1]
NAME = 'Pluto-Neon'

def recolor(data, accent):
    out = bytearray(data)
    assert data[:4] == b'Xcur'
    count = struct.unpack_from('<I', data, 12)[0]
    for i in range(count):
        kind, size, pos = struct.unpack_from('<III', data, 16 + i * 12)
        if kind != 0xfffd0002:
            continue
        header, _, _, _, width, height, hx, hy, delay = struct.unpack_from('<9I', data, pos)
        assert hx < width and hy < height
        for offset in range(pos + header, pos + header + width * height * 4, 4):
            value = struct.unpack_from('<I', data, offset)[0]
            a = value >> 24
            if not a:
                continue
            # Xcursor uses premultiplied ARGB. Recover luminance before tinting.
            lum = min(1, max((value >> 16) & 255, (value >> 8) & 255, value & 255) / a)
            dark = (6, 10, 18)
            rgb = [round((low + (high - low) * lum) * a / 255) for low, high in zip(dark, accent)]
            struct.pack_into('<I', out, offset, (a << 24) | (rgb[0] << 16) | (rgb[1] << 8) | rgb[2])
    return out

def main():
    dest = ROOT / 'assets/cursors' / NAME
    dest.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as temp:
        with tarfile.open(ROOT / 'third_party/Bibata/Bibata-Modern-Ice-2.0.7.tar.xz') as archive:
            archive.extractall(temp, filter='data')
        source = Path(temp) / 'Bibata-Modern-Ice/cursors'
        cursors = dest / 'cursors'
        cursors.mkdir(exist_ok=True)
        for path in source.iterdir():
            target = cursors / path.name
            if path.is_symlink():
                if target.is_symlink():
                    target.unlink()
                target.symlink_to(path.readlink())
            else:
                accent = (181, 154, 255) if path.name in {'watch', 'left_ptr_watch', 'progress', 'wait'} else (65, 217, 232)
                target.write_bytes(recolor(path.read_bytes(), accent))
        for path in cursors.iterdir():
            assert path.exists(), f'Broken alias: {path}'
    (dest / 'index.theme').write_text('[Icon Theme]\nName=Pluto Neon\nComment=Cyan and violet Bibata variant for Pluto Neon\nInherits=Adwaita\n')
    (dest / 'cursor.theme').write_text('[Icon Theme]\nInherits=Pluto-Neon\n')
    shutil.copyfile(ROOT / 'third_party/Bibata/LICENSE', dest / 'LICENSE')
    print(f'Built {len(list(cursors.iterdir()))} cursor names in {dest}')

if __name__ == '__main__':
    main()
