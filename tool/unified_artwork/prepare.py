"""Prepare offline, compressed Canvas path commands for the experimental APK."""
import csv
import gzip
import hashlib
import re
import struct
import subprocess
from pathlib import Path
from xml.etree import ElementTree

import vtracer
from PIL import Image

groups = ['a_letter_styles', 'b_letter_styles', 'stylish_frames', 'templates',
          'tagra_muqabla_stickers']
out = Path('assets/dart_paths')
out.mkdir(exist_ok=True)
rows = []
for group in groups:
    for original in sorted((Path('assets') / group).glob('*.png')):
        fixture = Path('test/fixtures/reference_artwork') / group / original.name
        data = original.read_bytes()
        assert fixture.read_bytes() == data, original
        with Image.open(original) as image:
            width, height = image.size
            alpha = image.convert('RGBA').getchannel('A').getextrema()
        blob = hashlib.sha1(b'blob ' + str(len(data)).encode() + b'\0' + data).hexdigest()
        rows.append([original, width, height, *alpha, len(data), blob])
        if group == 'tagra_muqabla_stickers' or original.name == 'A_Style_06.png':
            continue
        svg = vtracer.Config(optimize=0, filter_speckle=2, color_precision=7,
                             path_precision=1).convert_bytes(data)
        paths = list(ElementTree.fromstring(svg))
        buffer = bytearray(struct.pack('<HHI', width, height, len(paths)))
        for path in paths:
            assert set(path.attrib) == {'fill', 'd'}, path.attrib.keys()
            buffer.extend(struct.pack('<I', int(path.attrib['fill'][1:], 16) | 0xff000000))
            tokens = iter(re.findall(r'[A-Za-z]|-?(?:\d*\.\d+|\d+)', path.attrib['d']))
            for op in tokens:
                count = {'M': 2, 'L': 2, 'C': 6, 'Z': 0}[op]
                buffer.append(ord(op))
                coords = [round(float(next(tokens))*10) for _ in range(count)]
                buffer.extend(struct.pack('<'+'h'*count, *coords))
            buffer.append(0)
        (out / (original.stem + '.path.gz')).write_bytes(gzip.compress(buffer, compresslevel=6, mtime=0))
assert len(rows) == 54
with open('artwork-inventory.csv', 'w') as report:
    writer = csv.writer(report)
    writer.writerow(['path','width','height','alpha_min','alpha_max','bytes','git_blob'])
    writer.writerows(rows)
manifest = Path('pubspec.yaml')
text = manifest.read_text()
for group in groups:
    entry = f'    - assets/{group}/\n'
    assert text.count(entry) == 1
    text = text.replace(entry, '')
manifest.write_text(text.replace('    - assets/fonts/licenses/', '    - assets/dart_paths/\n    - assets/fonts/licenses/'))
