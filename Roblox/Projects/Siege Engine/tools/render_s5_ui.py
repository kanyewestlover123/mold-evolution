"""Offline inspection of actual headless UI layout. Approximate font, no Roblox renderer."""
import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

data = json.loads(Path('build/s5-ui-layout.json').read_text())
W, H = 390, 844
INK = (52, 69, 48)
FONT = 'C:/Windows/Fonts/arialbd.ttf'

def rgb(c):
    return tuple(round(v * 255) for v in c)

def render(node, canvas, box, root=False):
    x, y, w, h = box
    if not node.get('visible', True):
        return
    layer = Image.new('RGBA', (W, H))
    d = ImageDraw.Draw(layer)
    if node['transparency'] < 1:
        fill = rgb(node['color']) + (round((1 - node['transparency']) * 255),)
        framed = node['class'] in ('TextButton', 'ViewportFrame') or node['name'].startswith('Seed') or node['name'] in ('Row', 'BallShop', 'MyCritters')
        d.rounded_rectangle((x, y, x + w, y + h), radius=7 if framed else 0, fill=fill, outline=INK if framed else None, width=3)
    text = node.get('text', '')
    if text:
        font_size = min(24, max(10, int(h * 0.72))) if node.get('scaled', True) else node.get('textSize', 14)
        text_lines = text.split('\n')
        while font_size > 7:
            font = ImageFont.truetype(FONT, font_size)
            if max(d.textlength(line, font=font) for line in text_lines) <= w - 3:
                break
            font_size -= 1
        font = ImageFont.truetype(FONT, font_size)
        line_height = font_size + 2
        top = y + (h - len(text_lines) * line_height) / 2
        for line in text_lines:
            length = d.textlength(line, font=font)
            tx = x + (w - length) / 2
            if node.get('align') == 'Left': tx = x
            if node.get('align') == 'Right': tx = x + w - length
            d.text((tx, top), line, font=font, fill=rgb(node.get('textColor', [1, 1, 1])))
            top += line_height
    canvas.alpha_composite(layer)
    children_layer = Image.new('RGBA', (W, H))
    list_y = 0
    for child in node.get('children', []):
        sx, ox, sy, oy = child['position']
        sw, ow, sh, oh = child['size']
        cw, ch = child.get('absolute', [w * sw + ow, h * sh + oh])
        ax, ay = child.get('anchor', [0, 0])
        cx, cy = x + w * sx + ox - ax * cw, y + h * sy + oy - ay * ch
        if node['name'] == 'List' and child['name'].startswith(('Seed', 'Row')):
            if node.get('horizontal'):
                cx = x + list_y
                list_y += cw + 12
            else:
                cy = y + list_y
                list_y += ch + 12
        render(child, children_layer, (cx, cy, cw, ch))
    if node['class'] == 'ScrollingFrame':
        mask = Image.new('L', (W, H))
        ImageDraw.Draw(mask).rectangle((x, y, x + w, y + h), fill=255)
        clipped = Image.new('RGBA', (W, H))
        clipped.paste(children_layer, mask=mask)
        canvas.alpha_composite(clipped)
    else:
        canvas.alpha_composite(children_layer)

for key in ('shop', 'inventory'):
    root = data[key]
    image = Image.new('RGBA', (W, H), (220, 238, 208))
    w, h = root['absolute']
    render(root, image, ((W - w) / 2, H * 0.52 - h / 2, w, h), True)
    image.convert('RGB').save(f'build/s5-{key}-layout.png')
print('Saved offline UI layout previews (approximate type, no 3D viewports).')
