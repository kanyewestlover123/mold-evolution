"""One contact sheet per zone from assets/s19/renders (after tools/s19_blender_zones.py)."""
import json
from pathlib import Path
from PIL import Image, ImageDraw

R = Path(__file__).resolve().parents[1]
data = json.loads((R / 'assets/s19/zones.json').read_text())
renders = R / 'assets/s19/renders'
out = R.parents[1] / 'References' / 'Images' / 'S19' / 'blender'
out.mkdir(parents=True, exist_ok=True)
zones = {}
for name, m in data.items():
    zones.setdefault(m['zone'], []).append(name)
for z, names in sorted(zones.items()):
    cell = 300
    cols = 4
    rows = (len(names) + cols - 1) // cols
    sheet = Image.new('RGB', (cols * cell, rows * (cell + 24)), (235, 242, 250))
    d = ImageDraw.Draw(sheet)
    for i, n in enumerate(names):
        img = Image.open(renders / (n + '.png')).convert('RGBA').resize((cell, cell))
        x, y = (i % cols) * cell, (i // cols) * (cell + 24)
        # pre-S24 fix (S19-11): renders are see-through; each sits on a mid sky blue tile
        tile = Image.new('RGBA', (cell, cell), (120, 180, 235, 255))
        tile.alpha_composite(img)
        sheet.paste(tile.convert('RGB'), (x, y))
        d.text((x + 8, y + cell + 4), '%s (%d parts)' % (n, len(data[n]['pieces'])), fill=(30, 30, 40))
    sheet.save(out / ('zone%02d.png' % z))
    print('zone', z, len(names), 'models')
