"""One gallery per zone from assets/s20/renders (after tools/s20_blender_plants.py).

Writes References/Images/S20/zone07.png .. zone20.png, commonest plant first.
"""
import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

R = Path(__file__).resolve().parents[1]
data = json.loads((R / 'assets/s20/plants.json').read_text())
renders = R / 'assets/s20/renders'
out = R.parents[1] / 'References' / 'Images' / 'S20'
out.mkdir(parents=True, exist_ok=True)
try:
    font = ImageFont.truetype('arialbd.ttf', 18)
except OSError:
    font = ImageFont.load_default()
zones = {}
for pid, d in data['defs'].items():
    zones.setdefault(d['band'], []).append(pid)
for z, ids in sorted(zones.items()):
    ids.sort(key=lambda p: -data['defs'][p]['odds'])
    cell, cols = 300, 4
    rows = (len(ids) + cols - 1) // cols
    sheet = Image.new('RGB', (cols * cell, rows * (cell + 30)), (235, 242, 250))
    d = ImageDraw.Draw(sheet)
    for i, pid in enumerate(ids):
        img = Image.open(renders / (pid + '.png')).convert('RGB').resize((cell, cell))
        x, y = (i % cols) * cell, (i // cols) * (cell + 30)
        sheet.paste(img, (x, y))
        p = data['plants'][pid]
        d.text((x + 8, y + cell + 5), '%d. %s (%d)' % (i + 1, data['defs'][pid]['name'], len(p['pieces'])), fill=(30, 30, 40), font=font)
    sheet.save(out / ('zone%02d.png' % z))
    print('zone', z, len(ids))
